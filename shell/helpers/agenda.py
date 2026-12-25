#!/usr/bin/env python3
"""Calendar events for mochi, from iCal (.ics) links, files or folders (standard library only).

usage: agenda.py '<sources json>' <days back> <days ahead>
  sources: [{"name": "Work", "url": "https://... or webcal://..."}, {"name": "Home", "path": "~/cal"},
            {"name": "iCloud", "kind": "caldav", "caldav": "caldav.icloud.com", "user": "me@icloud.com",
             "account": "<id>", "hidden": ["<calendar href>"]}]
  A Google calendar's "secret address in iCal format" is a link; CalDAV accounts (iCloud,
  Fastmail, Nextcloud, Radicale...) sign in with a user name and an app password, kept in the
  keyring (secret-tool) or, without one, in a private file.
       agenda.py --login '{"server": ..., "user": ..., "account": ..., "label": ...}'
  checks a CalDAV account (password in $MOCHI_CAL_PASSWORD) and saves its password;
       agenda.py --forget <account>
  deletes it.

Prints {"events": [{title, start, end, allDay, location, calendar, color}], "errors": [...],
"accounts": {"<account>": [{href, name, color}]}} with start / end in epoch milliseconds. Repeating events are expanded within the window
(FREQ DAILY / WEEKLY / MONTHLY / YEARLY with INTERVAL, COUNT, UNTIL, BYDAY, BYMONTHDAY,
BYMONTH, BYSETPOS, WKST, EXDATE, RECURRENCE-ID). Links are cached so the last copy is used while offline.
"""

import base64
import hashlib
import http.client
import json
import os
import subprocess
import sys
import urllib.error
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET
from datetime import date, datetime, timedelta, timezone
from pathlib import Path

try:
    from zoneinfo import ZoneInfo
except ImportError:  # very old Python
    ZoneInfo = None



def local_zone():
    """The system's time zone with its daylight-saving rules. datetime.now().astimezone() is only
    today's fixed offset: a summer event read in winter came out an hour off, and an all-day event
    then spilled onto the next day too."""
    if ZoneInfo is not None:
        name = os.environ.get("TZ", "").lstrip(":")
        try:
            if name:
                return ZoneInfo(name)
        except Exception:
            pass
        try:
            with open("/etc/localtime", "rb") as f:
                return ZoneInfo.from_file(f, key="localtime")
        except Exception:
            pass
    return datetime.now().astimezone().tzinfo


LOCAL = local_zone()
CACHE = Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache") / "mochi-shell" / "calendars"
DAYS = ["MO", "TU", "WE", "TH", "FR", "SA", "SU"]
# Windows / Outlook zone names that show up in TZID
WINDOWS_ZONES = {
    "Israel Standard Time": "Asia/Jerusalem", "UTC": "UTC", "GMT Standard Time": "Europe/London",
    "W. Europe Standard Time": "Europe/Berlin", "Central Europe Standard Time": "Europe/Budapest",
    "Romance Standard Time": "Europe/Paris", "Eastern Standard Time": "America/New_York",
    "Central Standard Time": "America/Chicago", "Mountain Standard Time": "America/Denver",
    "Pacific Standard Time": "America/Los_Angeles", "India Standard Time": "Asia/Kolkata",
    "China Standard Time": "Asia/Shanghai", "Tokyo Standard Time": "Asia/Tokyo",
    "AUS Eastern Standard Time": "Australia/Sydney", "Russian Standard Time": "Europe/Moscow",
}


def zone(name):
    if not name or ZoneInfo is None:
        return LOCAL
    name = name.strip('"')
    for candidate in (name, WINDOWS_ZONES.get(name), name.split("/", 1)[-1] if "/" in name else None):
        if not candidate:
            continue
        try:
            return ZoneInfo(candidate)
        except Exception:
            pass
    return LOCAL


def unescape(text):
    out, i = [], 0
    while i < len(text):
        c = text[i]
        if c == "\\" and i + 1 < len(text):
            n = text[i + 1]
            out.append("\n" if n in "nN" else n)
            i += 2
        else:
            out.append(c)
            i += 1
    return "".join(out)


def parse_line(line):
    """'NAME;P=V;Q="x:y":value' -> (NAME, {P: V}, value)"""
    quoted, cut = False, None
    for i, c in enumerate(line):
        if c == '"':
            quoted = not quoted
        elif c == ":" and not quoted:
            cut = i
            break
    if cut is None:
        return None
    head, value = line[:cut], line[cut + 1:]
    parts = head.split(";")
    params = {}
    for p in parts[1:]:
        if "=" in p:
            k, v = p.split("=", 1)
            params[k.upper()] = v
    return parts[0].upper(), params, value


def parse_ics(text):
    """The VEVENTs of a calendar as dicts of NAME -> [(params, value)]."""
    lines = []
    for raw in text.replace("\r\n", "\n").replace("\r", "\n").split("\n"):
        if raw[:1] in (" ", "\t") and lines:
            lines[-1] += raw[1:]
        else:
            lines.append(raw)
    events, current, depth = [], None, 0
    for line in lines:
        parsed = parse_line(line)
        if not parsed:
            continue
        name, params, value = parsed
        if name == "BEGIN":
            if value.upper() == "VEVENT" and current is None:
                current, depth = {}, 0
            elif current is not None:
                depth += 1  # a VALARM inside the event
        elif name == "END":
            if current is not None:
                if depth:
                    depth -= 1
                elif value.upper() == "VEVENT":
                    events.append(current)
                    current = None
        elif current is not None and not depth:
            current.setdefault(name, []).append((params, value))
    return events


def when(params, value):
    """-> (aware datetime, all day?)"""
    value = value.strip()
    if params.get("VALUE", "").upper() == "DATE" or (len(value) == 8 and value.isdigit()):
        d = datetime.strptime(value[:8], "%Y%m%d")
        return d.replace(tzinfo=LOCAL), True
    utc = value.endswith("Z")
    d = datetime.strptime(value.rstrip("Z")[:15], "%Y%m%dT%H%M%S")
    if utc:
        return d.replace(tzinfo=timezone.utc), False
    return d.replace(tzinfo=zone(params.get("TZID"))), False


def duration(text):
    """ISO 8601 duration ('PT1H30M', 'P1D', '-PT15M') -> timedelta"""
    text = text.strip()
    sign = -1 if text.startswith("-") else 1
    text = text.lstrip("+-")[1:]  # drop the P
    days = seconds = 0
    num, in_time = "", False
    for c in text:
        if c == "T":
            in_time = True
        elif c.isdigit():
            num += c
        else:
            n = int(num or 0)
            num = ""
            if c == "W":
                days += 7 * n
            elif c == "D":
                days += n
            elif c == "H":
                seconds += 3600 * n
            elif c == "M" and in_time:
                seconds += 60 * n
            elif c == "S":
                seconds += n
    return sign * timedelta(days=days, seconds=seconds)


def month_days(year, month):
    first = date(year, month, 1)
    return [first + timedelta(d) for d in range((date(year + month // 12, month % 12 + 1, 1) - first).days)]


def on_weekdays(days, byday):
    """the days (a month's, in order) BYDAY asks for: "TU" is every Tuesday, "2TU" the second,
    "-1FR" the last Friday"""
    out = set()
    for d in byday:
        same = [x for x in days if x.weekday() == DAYS.index(d[-2:])]
        n = int(d[:-2]) if d[:-2] not in ("", "+") else 0
        if n == 0:
            out.update(same)
        elif abs(n) <= len(same):
            out.add(same[n - 1] if n > 0 else same[n])
    return out


def on_monthdays(days, bymonthday):
    """the days (a month's, in order) BYMONTHDAY asks for: -1 is the last"""
    return {days[n - 1] if n > 0 else days[n] for n in bymonthday if 0 < abs(n) <= len(days)}


def occurrences(start, rule, window_end):
    """start times (wall clock in the event's zone) of a repeating event up to window_end"""
    r = {}
    for part in rule.split(";"):
        if "=" in part:
            k, v = part.split("=", 1)
            r[k.upper()] = v.upper()
    freq = r.get("FREQ", "")
    interval = max(1, int(r.get("INTERVAL", "1") or 1))
    count = int(r["COUNT"]) if "COUNT" in r else None
    until = None
    if "UNTIL" in r:
        until, _ = when({}, r["UNTIL"])
        if len(r["UNTIL"]) == 8:
            until = until + timedelta(days=1) - timedelta(seconds=1)

    def numbers(name):
        return [int(x) for x in r.get(name, "").split(",") if x]

    byday = [d for d in r.get("BYDAY", "").split(",") if d]
    bymonthday, bymonth, bysetpos = numbers("BYMONTHDAY"), numbers("BYMONTH"), numbers("BYSETPOS")
    tz = start.tzinfo
    wall = start.replace(tzinfo=None)
    first = wall.date()
    # the week starts on WKST: it decides which weeks "every 2 weeks" means
    week = first - timedelta(days=(first.weekday() - DAYS.index(r.get("WKST", "MO"))) % 7)

    def in_month(year, month):
        days = month_days(year, month)
        if not byday and not bymonthday:
            return on_monthdays(days, [first.day])
        chosen = set(days)
        if byday:
            chosen &= on_weekdays(days, byday)
        if bymonthday:
            chosen &= on_monthdays(days, bymonthday)
        return chosen

    def period(k):
        """(first day, the days that fit) of the k-th day / week / month / year"""
        k *= interval
        if freq == "DAILY":
            d = first + timedelta(days=k)
            fits = (not byday or DAYS[d.weekday()] in {x[-2:] for x in byday}) and \
                (not bymonthday or d in on_monthdays(month_days(d.year, d.month), bymonthday))
            return d, {d} if fits else set()
        if freq == "WEEKLY":
            begin = week + timedelta(weeks=k)
            weekdays = {x[-2:] for x in byday} or {DAYS[first.weekday()]}
            return begin, {d for d in (begin + timedelta(days=i) for i in range(7)) if DAYS[d.weekday()] in weekdays}
        if freq == "MONTHLY":
            m = first.month - 1 + k
            year, month = first.year + m // 12, m % 12 + 1
            return date(year, month, 1), in_month(year, month)
        year = first.year + k
        return date(year, 1, 1), set().union(*(in_month(year, m) for m in bymonth or [first.month]))

    if freq not in ("DAILY", "WEEKLY", "MONTHLY", "YEARLY"):
        return
    # (a day over: the window's end is in another time zone than the event)
    stop = window_end.date() + timedelta(days=1)
    made = k = 0
    while True:
        begin, days = period(k)
        k += 1
        if begin > stop:
            return
        days = sorted(d for d in days if not bymonth or d.month in bymonth)
        if bysetpos:
            days = sorted({days[n - 1] if n > 0 else days[n] for n in bysetpos if 0 < abs(n) <= len(days)})
        for d in days:
            occ = datetime.combine(d, wall.time()).replace(tzinfo=tz)
            if occ < start:
                continue
            if (until and occ > until) or occ > window_end:
                return
            made += 1
            if count is not None and made > count:
                return
            yield occ


def events_of(text, source, window_start, window_end):
    out = []
    raw = parse_ics(text)
    # one-off changes to repeating events: UID -> {original start: event}
    overrides = {}
    for ev in raw:
        if "RECURRENCE-ID" in ev:
            p, v = ev["RECURRENCE-ID"][0]
            try:
                overrides.setdefault(ev.get("UID", [({}, "")])[0][1], {})[when(p, v)[0].timestamp()] = ev
            except ValueError:
                pass

    def one(ev, start=None):
        if ev.get("STATUS", [({}, "")])[0][1].upper() == "CANCELLED" or "DTSTART" not in ev:
            return None
        p, v = ev["DTSTART"][0]
        s, all_day = when(p, v)
        if "DTEND" in ev:
            e, _ = when(*ev["DTEND"][0])
        elif "DURATION" in ev:
            e = s + duration(ev["DURATION"][0][1])
        else:
            e = s + (timedelta(days=1) if all_day else timedelta(0))
        if start is not None:
            e, s = start + (e - s), start
        if e < window_start or s > window_end:
            return None
        return {
            "title": unescape(ev.get("SUMMARY", [({}, "")])[0][1]) or "(No title)",
            "start": int(s.timestamp() * 1000),
            "end": int(e.timestamp() * 1000),
            "allDay": all_day,
            "location": unescape(ev.get("LOCATION", [({}, "")])[0][1]),
            "calendar": source.get("name", ""),
            "color": source.get("color", ""),
        }

    def items(ev):
        if "RECURRENCE-ID" in ev or "RRULE" not in ev:
            yield one(ev)
            return
        if "DTSTART" not in ev:
            return
        start, _ = when(*ev["DTSTART"][0])
        skip = set()
        for p, v in ev.get("EXDATE", []):
            for x in v.split(","):
                if x.strip():
                    skip.add(when(p, x)[0].timestamp())
        changed = overrides.get(ev.get("UID", [({}, "")])[0][1], {})
        for occ in occurrences(start, ev["RRULE"][0][1], window_end):
            t = occ.timestamp()
            if t not in skip and t not in changed:
                yield one(ev, occ)

    for ev in raw:
        try:
            out += [item for item in items(ev) if item]
        except (ValueError, OverflowError, IndexError) as e:
            # one event that can't be read used to take its whole calendar with it
            print(f"agenda: skipped an event: {e}", file=sys.stderr)
    return out


def fetch(url):
    url = url.strip()
    if url.startswith("webcal://"):
        url = "https://" + url[len("webcal://"):]
    CACHE.mkdir(parents=True, exist_ok=True)
    cached = CACHE / (hashlib.sha1(url.encode()).hexdigest() + ".ics")
    try:
        req = urllib.request.Request(url, headers={"User-Agent": "mochi-shell calendar"})
        with urllib.request.urlopen(req, timeout=20) as resp:
            text = resp.read().decode("utf-8", "replace")
        if "BEGIN:VCALENDAR" not in text:
            raise ValueError("not an iCal calendar")
        cached.write_text(text)
        return text, None
    except Exception as e:  # offline or broken: the last good copy
        if cached.exists():
            return cached.read_text(), f"{e} (showing the saved copy)"
        raise


def read_path(path):
    p = Path(os.path.expanduser(path))
    if p.is_dir():
        return "\n".join(f.read_text(errors="replace") for f in sorted(p.rglob("*.ics")))
    return p.read_text(errors="replace")


# --- CalDAV accounts ---

STATE = Path(os.environ.get("XDG_STATE_HOME") or Path.home() / ".local" / "state") / "mochi-shell"
SECRETS = STATE / "calendar-secrets.json"  # only without a keyring
NS = {"d": "DAV:", "c": "urn:ietf:params:xml:ns:caldav", "a": "http://apple.com/ns/ical/"}
USER_AGENT = "mochi-shell calendar"


class CalError(Exception):
    pass


class _NoRedirect(urllib.request.HTTPRedirectHandler):
    # urllib only follows redirects for GET: dav() follows them itself, keeping the method
    def redirect_request(self, *args, **kwargs):
        return None


_OPENER = urllib.request.build_opener(_NoRedirect)


def dav(method, url, user, password, body=None, depth=None):
    """One WebDAV request; returns (final url, response text)."""
    auth = "Basic " + base64.b64encode(f"{user}:{password}".encode()).decode()
    for _ in range(8):
        headers = {"User-Agent": USER_AGENT, "Authorization": auth}
        if body is not None:
            headers["Content-Type"] = "application/xml; charset=utf-8"
        if depth is not None:
            headers["Depth"] = str(depth)
        req = urllib.request.Request(url, data=body.encode() if body is not None else None, method=method, headers=headers)
        try:
            with _OPENER.open(req, timeout=20) as resp:
                return resp.geturl(), resp.read().decode("utf-8", "replace")
        except urllib.error.HTTPError as e:
            location = e.headers.get("Location")
            if e.code in (301, 302, 303, 307, 308) and location:
                new = urllib.parse.urljoin(url, location)
                # never hand the password to a plain-http address the server points at
                if url.startswith("https:") and not new.startswith("https:"):
                    raise CalError("the server redirected to an insecure (http) address")
                url = new
                continue
            if e.code == 401:
                raise CalError("wrong user name or password (most services want an app password)")
            if e.code == 403:
                raise CalError("the server refused (403): check the user name and the app password")
            raise CalError(f"{e.code} {e.reason} ({url})")
        except urllib.error.URLError as e:
            raise CalError(f"can't reach the server: {e.reason}")
        # cut off or timed out while answering: urllib passes these on as they are
        except (OSError, http.client.HTTPException) as e:
            raise CalError(f"the connection to the server broke: {e or type(e).__name__}")
    raise CalError("too many redirects")


def responses(text):
    """(href, [found <prop> elements]) for each <response> of a multistatus."""
    try:
        root = ET.fromstring(text)
    except ET.ParseError:
        raise CalError("the server's answer isn't CalDAV (is it the right address?)")
    for r in root.iter("{DAV:}response"):
        href = urllib.parse.unquote(r.findtext("d:href", "", NS).strip())
        props = [ps.find("d:prop", NS) for ps in r.findall("d:propstat", NS)
                 if " 200" in ps.findtext("d:status", "", NS) and ps.find("d:prop", NS) is not None]
        yield href, props


def found(props, path):
    for p in props:
        e = p.find(path, NS)
        if e is not None:
            return e
    return None


def server_url(server):
    url = server.strip()
    if "://" not in url:
        url = "https://" + url
    return url


# (with a calendar's own properties too: the address may be one calendar)
PRINCIPAL = ('<d:propfind xmlns:d="DAV:" xmlns:c="urn:ietf:params:xml:ns:caldav" xmlns:a="http://apple.com/ns/ical/">'
             '<d:prop><d:current-user-principal/><c:calendar-home-set/><d:resourcetype/><d:displayname/>'
             '<a:calendar-color/><c:supported-calendar-component-set/></d:prop></d:propfind>')
LISTING = ('<d:propfind xmlns:d="DAV:" xmlns:c="urn:ietf:params:xml:ns:caldav" xmlns:a="http://apple.com/ns/ical/">'
           '<d:prop><d:resourcetype/><d:displayname/><a:calendar-color/><c:supported-calendar-component-set/>'
           '</d:prop></d:propfind>')


def calendar_of(href, props, base):
    """{href, name, color} for a calendar that holds events, else None."""
    kind = found(props, "d:resourcetype")
    if kind is None or kind.find("c:calendar", NS) is None:
        return None
    comps = found(props, "c:supported-calendar-component-set")
    if comps is not None and comps.findall("c:comp", NS) and not any(c.get("name") == "VEVENT" for c in comps.findall("c:comp", NS)):
        return None  # a task list
    name = (found(props, "d:displayname").text or "").strip() if found(props, "d:displayname") is not None else ""
    color = (found(props, "a:calendar-color").text or "").strip() if found(props, "a:calendar-color") is not None else ""
    if len(color) == 9 and color.startswith("#"):
        color = color[:7]  # #RRGGBBAA
    url = urllib.parse.urljoin(base, href)
    return {"href": url, "name": name or href.rstrip("/").rsplit("/", 1)[-1], "color": color}


def discover(server, user, password):
    """The account's calendars: the address may be the server, the principal, the calendar home
    or one calendar. A bare server tries /.well-known/caldav first."""
    url = server_url(server)
    path = urllib.parse.urlsplit(url).path
    starts = [urllib.parse.urljoin(url, "/.well-known/caldav"), url] if path in ("", "/") else [url]
    home, error = None, None
    for start in starts:
        try:
            base, text = dav("PROPFIND", start, user, password, PRINCIPAL, 0)
            for href, props in responses(text):
                own = calendar_of(href, props, base)
                if own:
                    return [own]
                h = found(props, "c:calendar-home-set/d:href")
                if h is not None and h.text:
                    home = urllib.parse.urljoin(base, h.text.strip())
                    break
                p = found(props, "d:current-user-principal/d:href")
                if p is not None and p.text:
                    pbase, ptext = dav("PROPFIND", urllib.parse.urljoin(base, p.text.strip()), user, password, PRINCIPAL, 0)
                    for _, pprops in responses(ptext):
                        h = found(pprops, "c:calendar-home-set/d:href")
                        if h is not None and h.text:
                            home = urllib.parse.urljoin(pbase, h.text.strip())
                            break
                break
        except CalError as e:
            if "password" in str(e) or "refused" in str(e):
                raise
            error = e
        if home:
            break
    if not home:
        raise error or CalError("no calendars at that address (try the full CalDAV address)")
    base, text = dav("PROPFIND", home, user, password, LISTING, 1)
    calendars = [c for c in (calendar_of(h, p, base) for h, p in responses(text)) if c]
    if not calendars:
        raise CalError("signed in, but the account has no calendars")
    return calendars


def calendar_events(href, user, password, window_start, window_end):
    fmt = "%Y%m%dT%H%M%SZ"
    s = window_start.astimezone(timezone.utc).strftime(fmt)
    e = window_end.astimezone(timezone.utc).strftime(fmt)
    body = ('<c:calendar-query xmlns:d="DAV:" xmlns:c="urn:ietf:params:xml:ns:caldav"><d:prop><c:calendar-data/>'
            '</d:prop><c:filter><c:comp-filter name="VCALENDAR"><c:comp-filter name="VEVENT">'
            f'<c:time-range start="{s}" end="{e}"/></c:comp-filter></c:comp-filter></c:filter></c:calendar-query>')
    _, text = dav("REPORT", href, user, password, body, 1)
    return "\n".join((found(props, "c:calendar-data").text or "") for _, props in responses(text)
                     if found(props, "c:calendar-data") is not None)


def read_account(source, window_start, window_end):
    """[(calendar, ics text)] of a signed-in account, minus the calendars hidden in Settings.
    Offline: the last copy."""
    account = source.get("account", "")
    cached = CACHE / f"caldav-{hashlib.sha1(account.encode()).hexdigest()}.json"
    password = secret_get(account)
    if password is None:
        raise CalError("signed out (sign in again in Settings > Calendars)")
    try:
        calendars = discover(source.get("caldav", ""), source.get("user", ""), password)
        for c in calendars:
            c["text"] = "" if c["href"] in source.get("hidden", []) else \
                calendar_events(c["href"], source.get("user", ""), password, window_start, window_end)
        CACHE.mkdir(parents=True, exist_ok=True)
        tmp = cached.with_suffix(".tmp")
        tmp.write_text(json.dumps(calendars))
        tmp.replace(cached)
        return calendars, None
    except CalError as e:
        if cached.exists() and "password" not in str(e):
            return json.loads(cached.read_text()), f"{e} (showing the saved copy)"
        raise


def secret_get(account):
    if not account:
        return None
    try:
        r = subprocess.run(["secret-tool", "lookup", "application", "mochi-shell", "calendar", account],
                           capture_output=True, text=True, timeout=20, stdin=subprocess.DEVNULL)
        if r.returncode == 0 and r.stdout:
            return r.stdout
    except (OSError, subprocess.TimeoutExpired):
        pass
    try:
        return json.loads(SECRETS.read_text()).get(account)
    except (OSError, ValueError):
        return None


def secrets_file(change):
    try:
        data = json.loads(SECRETS.read_text())
    except (OSError, ValueError):
        data = {}
    if not change(data):
        return
    STATE.mkdir(parents=True, exist_ok=True)
    tmp = SECRETS.with_suffix(".tmp")
    fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "w") as f:
        json.dump(data, f)
    os.replace(tmp, SECRETS)


def secret_store(account, label, password):
    """Where it went: "keyring", or "file" when there's no keyring to keep it in."""
    try:
        r = subprocess.run(["secret-tool", "store", "--label", label, "application", "mochi-shell", "calendar", account],
                           input=password, capture_output=True, text=True, timeout=120)
        if r.returncode == 0:
            secrets_file(lambda d: d.pop(account, None) is not None)
            return "keyring"
    except (OSError, subprocess.TimeoutExpired):
        pass
    secrets_file(lambda d: d.update({account: password}) or True)
    return "file"


def secret_forget(account):
    try:
        subprocess.run(["secret-tool", "clear", "application", "mochi-shell", "calendar", account],
                       capture_output=True, timeout=20, stdin=subprocess.DEVNULL)
    except (OSError, subprocess.TimeoutExpired):
        pass
    secrets_file(lambda d: d.pop(account, None) is not None)
    cached = CACHE / f"caldav-{hashlib.sha1(account.encode()).hexdigest()}.json"
    cached.unlink(missing_ok=True)


def login(info):
    password = os.environ.get("MOCHI_CAL_PASSWORD", "")
    try:
        if not info.get("server") or not info.get("user") or not password:
            raise CalError("fill in the server, the user name and the password")
        calendars = discover(info["server"], info["user"], password)
        where = secret_store(info["account"], info.get("label") or "mochi-shell calendar", password)
        return {"ok": True, "calendars": calendars, "where": where}
    except Exception as e:
        return {"ok": False, "error": str(e)}


def main():
    if len(sys.argv) > 2 and sys.argv[1] == "--login":
        json.dump(login(json.loads(sys.argv[2])), sys.stdout)
        return
    if len(sys.argv) > 2 and sys.argv[1] == "--forget":
        secret_forget(sys.argv[2])
        json.dump({"ok": True}, sys.stdout)
        return
    sources = json.loads(sys.argv[1]) if len(sys.argv) > 1 else []
    back = int(sys.argv[2]) if len(sys.argv) > 2 else 45
    ahead = int(sys.argv[3]) if len(sys.argv) > 3 else 200
    now = datetime.now().astimezone()
    window_start, window_end = now - timedelta(days=back), now + timedelta(days=ahead)
    events, errors, accounts = [], [], {}
    for source in sources:
        name = source.get("name") or source.get("url") or source.get("path") or source.get("caldav") or "calendar"
        try:
            if source.get("kind") == "caldav":
                if not source.get("account"):
                    continue
                calendars, warning = read_account(source, window_start, window_end)
                if warning:
                    errors.append(f"{name}: {warning}")
                accounts[source["account"]] = [{k: c[k] for k in ("href", "name", "color")} for c in calendars]
                for c in calendars:
                    if c["href"] not in source.get("hidden", []):
                        own = {"name": c["name"] if len(calendars) > 1 else (name or c["name"]),
                               "color": source.get("color") or c["color"]}
                        events += events_of(c["text"], own, window_start, window_end)
                continue
            if source.get("url"):
                text, warning = fetch(source["url"])
                if warning:
                    errors.append(f"{name}: {warning}")
            elif source.get("path"):
                text = read_path(source["path"])
            else:
                continue
            events += events_of(text, source, window_start, window_end)
        except Exception as e:
            errors.append(f"{name}: {e}")
    events.sort(key=lambda e: (e["start"], not e["allDay"]))
    json.dump({"events": events, "errors": errors, "accounts": accounts}, sys.stdout)


if __name__ == "__main__":
    main()
