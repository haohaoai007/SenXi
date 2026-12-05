import Foundation

/// Zero-dependency Chinese Lunar date + 24 Solar Terms calculator.
public enum LunarCalendar {
    private struct SolarTermSpec {
        let name: String
        let month: Int
        let c21: Double
    }

    private static let solarTerms: [SolarTermSpec] = [
        SolarTermSpec(name: "小寒", month: 1, c21: 5.4055),
        SolarTermSpec(name: "大寒", month: 1, c21: 20.12),
        SolarTermSpec(name: "立春", month: 2, c21: 3.87),
        SolarTermSpec(name: "雨水", month: 2, c21: 18.73),
        SolarTermSpec(name: "惊蛰", month: 3, c21: 5.63),
        SolarTermSpec(name: "春分", month: 3, c21: 20.646),
        SolarTermSpec(name: "清明", month: 4, c21: 4.81),
        SolarTermSpec(name: "谷雨", month: 4, c21: 20.1),
        SolarTermSpec(name: "立夏", month: 5, c21: 5.52),
        SolarTermSpec(name: "小满", month: 5, c21: 21.04),
        SolarTermSpec(name: "芒种", month: 6, c21: 5.678),
        SolarTermSpec(name: "夏至", month: 6, c21: 21.37),
        SolarTermSpec(name: "小暑", month: 7, c21: 7.108),
        SolarTermSpec(name: "大暑", month: 7, c21: 22.83),
        SolarTermSpec(name: "立秋", month: 8, c21: 7.5),
        SolarTermSpec(name: "处暑", month: 8, c21: 23.13),
        SolarTermSpec(name: "白露", month: 9, c21: 7.646),
        SolarTermSpec(name: "秋分", month: 9, c21: 23.042),
        SolarTermSpec(name: "寒露", month: 10, c21: 8.318),
        SolarTermSpec(name: "霜降", month: 10, c21: 23.438),
        SolarTermSpec(name: "立冬", month: 11, c21: 7.438),
        SolarTermSpec(name: "小雪", month: 11, c21: 22.36),
        SolarTermSpec(name: "大雪", month: 12, c21: 7.18),
        SolarTermSpec(name: "冬至", month: 12, c21: 21.94)
    ]

    private static let lunarMonths = [
        "", "正月", "二月", "三月", "四月", "五月", "六月",
        "七月", "八月", "九月", "十月", "冬月", "腊月"
    ]

    private static let lunarDays = [
        "", "初一", "初二", "初三", "初四", "初五", "初六", "初七", "初八", "初九", "初十",
        "十一", "十二", "十三", "十四", "十五", "十六", "十七", "十八", "十九", "二十",
        "廿一", "廿二", "廿三", "廿四", "廿五", "廿六", "廿七", "廿八", "廿九", "三十"
    ]

    public static func lunarDateString(for date: Date = Date()) -> String {
        let cal = Calendar(identifier: .chinese)
        let comps = cal.dateComponents([.month, .day, .isLeapMonth], from: date)
        let m = comps.month ?? 1
        let d = comps.day ?? 1
        let leapPrefix = (comps.isLeapMonth == true) ? "闰" : ""
        let mText = (1...12).contains(m) ? lunarMonths[m] : "\(m)月"
        let dText = (1...30).contains(d) ? lunarDays[d] : "\(d)日"
        return "\(leapPrefix)\(mText)\(dText)"
    }

    public static func solarTermString(for date: Date = Date()) -> String {
        let gregorian = Calendar(identifier: .gregorian)
        let year = gregorian.component(.year, from: date)
        let todayStart = gregorian.startOfDay(for: date)

        var entries: [(name: String, date: Date)] = []
        for y in (year - 1)...(year + 1) {
            let yy = y % 100
            let leap = (yy - 1) / 4
            for spec in solarTerms {
                let day = Int(floor(Double(yy) * 0.2422 + spec.c21)) - leap
                if let d = gregorian.date(from: DateComponents(year: y, month: spec.month, day: day)) {
                    entries.append((spec.name, d))
                }
            }
        }

        var current = entries.first
        var next = entries.last
        for entry in entries {
            let diff = gregorian.dateComponents([.day], from: todayStart, to: entry.date).day ?? 0
            if diff == 0 {
                return "今日\(entry.name)"
            } else if diff < 0 {
                current = entry
            } else {
                next = entry
                break
            }
        }

        if let next,
           let days = gregorian.dateComponents([.day], from: todayStart, to: next.date).day,
           days > 0 && days <= 5,
           let current {
            return "\(current.name) · 距\(next.name)\(days)天"
        }
        return current?.name ?? ""
    }

    public static func easternWhisper(for date: Date = Date()) -> String {
        let lunar = lunarDateString(for: date)
        let solar = solarTermString(for: date)
        return solar.isEmpty ? lunar : "\(lunar) · \(solar)"
    }
}
