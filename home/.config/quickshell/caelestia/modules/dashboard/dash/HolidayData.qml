import QtQuick
import qs.services

// Holidays and fun days for the dashboard calendar, by country, plus your own days.
QtObject {
    id: root

    function easter(y: int): var {
        const a = y % 19, b = Math.floor(y / 100), c = y % 100;
        const d = Math.floor(b / 4), e = b % 4, f = Math.floor((b + 8) / 25);
        const g = Math.floor((b - f + 1) / 3), h = (19 * a + b - d - g + 15) % 30;
        const i = Math.floor(c / 4), k = c % 4, l = (32 + 2 * e + 2 * i - h - k) % 7;
        const m = Math.floor((a + 11 * h + 22 * l) / 451);
        const mo = Math.floor((h + l - 7 * m + 114) / 31), da = (h + l - 7 * m + 114) % 31 + 1;
        return new Date(y, mo - 1, da);
    }

    // the n-th weekday (0 = Sunday) of a month; n = -1 means the last one
    function nth(y: int, m: int, wd: int, n: int): int {
        if (n > 0) {
            const first = new Date(y, m, 1).getDay();
            return 1 + (wd - first + 7) % 7 + (n - 1) * 7;
        }
        const last = new Date(y, m + 1, 0);
        return last.getDate() - (last.getDay() - wd + 7) % 7;
    }

    function shift(d: date, days: int): var {
        return new Date(d.getFullYear(), d.getMonth(), d.getDate() + days);
    }

    // every event of a year as {m, d, name, fun}; m is 0-based
    function year(y: int): var {
        const out = [];
        const add = (m, d, name, fun) => out.push({m: m, d: d, name: name, fun: !!fun});
        const addDate = (dt, name, fun) => add(dt.getMonth(), dt.getDate(), name, fun);
        const reg = ExtrasState.calRegion;
        const E = easter(y);

        add(0, 1, "New Year's Day");
        add(11, 25, "Christmas Day");
        add(11, 31, "New Year's Eve", true);

        if (ExtrasState.calFun) {
            add(1, 14, "Valentine's Day", true);
            add(2, 17, "St. Patrick's Day", true);
            add(3, 1, "April Fools' Day", true);
            add(3, 22, "Earth Day", true);
            add(9, 31, "Halloween", true);
            add(11, 24, "Christmas Eve", true);
            addDate(E, "Easter Sunday", true);
            add(4, nth(y, 4, 0, 2), "Mother's Day", true);
            add(5, nth(y, 5, 0, 3), "Father's Day", true);
        }

        if (reg === "ph") {
            add(1, 25, "EDSA Revolution Anniversary");
            addDate(shift(E, -3), "Maundy Thursday");
            addDate(shift(E, -2), "Good Friday");
            addDate(shift(E, -1), "Black Saturday");
            add(3, 9, "Araw ng Kagitingan");
            add(4, 1, "Labor Day");
            add(5, 12, "Independence Day");
            add(7, 21, "Ninoy Aquino Day");
            add(7, nth(y, 7, 1, -1), "National Heroes Day");
            add(10, 1, "All Saints' Day");
            add(10, 2, "All Souls' Day");
            add(10, 30, "Bonifacio Day");
            add(11, 8, "Feast of the Immaculate Conception");
            add(11, 24, "Christmas Eve");
            add(11, 30, "Rizal Day");
        } else if (reg === "us") {
            add(0, nth(y, 0, 1, 3), "Martin Luther King Jr. Day");
            add(1, nth(y, 1, 1, 3), "Presidents' Day");
            add(4, nth(y, 4, 1, -1), "Memorial Day");
            add(5, 19, "Juneteenth");
            add(6, 4, "Independence Day");
            add(8, nth(y, 8, 1, 1), "Labor Day");
            add(9, nth(y, 9, 1, 2), "Columbus Day");
            add(10, 11, "Veterans Day");
            add(10, nth(y, 10, 4, 4), "Thanksgiving");
        } else if (reg === "uk") {
            addDate(shift(E, -2), "Good Friday");
            addDate(shift(E, 1), "Easter Monday");
            add(4, nth(y, 4, 1, 1), "Early May bank holiday");
            add(4, nth(y, 4, 1, -1), "Spring bank holiday");
            add(7, nth(y, 7, 1, -1), "Summer bank holiday");
            add(10, 5, "Bonfire Night", true);
            add(11, 26, "Boxing Day");
        } else if (reg === "ca") {
            addDate(shift(E, -2), "Good Friday");
            add(6, 1, "Canada Day");
            add(8, nth(y, 8, 1, 1), "Labour Day");
            add(9, nth(y, 9, 1, 2), "Thanksgiving");
            add(10, 11, "Remembrance Day");
            add(11, 26, "Boxing Day");
        } else if (reg === "au") {
            add(0, 26, "Australia Day");
            addDate(shift(E, -2), "Good Friday");
            addDate(shift(E, 1), "Easter Monday");
            add(3, 25, "Anzac Day");
            add(11, 26, "Boxing Day");
        }

        // your own days, one per line: 03-14 Pi day   or   2027-05-20 Anna's birthday
        for (const l of (ExtrasState.calCustom || "").split(/[;\n]/)) {
            const m = l.trim().match(/^(?:(\d{4})-)?(\d{1,2})-(\d{1,2})\s+(.+)$/);
            if (m && (!m[1] || Number(m[1]) === y))
                add(Number(m[2]) - 1, Number(m[3]), m[4], true);
        }
        return out;
    }

    function monthEvents(y: int, m: int): var {
        return year(y).filter(e => e.m === m).sort((a, b) => a.d - b.d);
    }

    // 0 = nothing, 1 = holiday, 2 = fun day (or yours)
    function kind(y: int, m: int, d: int): int {
        let k = 0;
        for (const e of year(y)) {
            if (e.m === m && e.d === d)
                k = Math.max(k, e.fun ? 2 : 1);
        }
        return k;
    }
}
