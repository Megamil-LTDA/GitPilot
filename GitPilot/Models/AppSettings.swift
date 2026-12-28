//
//  AppSettings.swift
//  GitPilot
//
//  Created with ❤️ for the open-source community
//  Licensed under MIT License
//

import Foundation

/// Application settings stored in UserDefaults
struct AppSettings: Codable {
    // Telegram Integration
    var telegramBotToken: String?
    var telegramChatId: String?
    var telegramNotificationsEnabled: Bool
    
    // Teams/Power Automate Integration
    var teamsWebhookUrl: String?
    var teamsNotificationsEnabled: Bool
    
    // Notifications
    var nativeNotificationsEnabled: Bool
    var notifyOnSuccess: Bool
    var notifyOnFailure: Bool
    
    // App Behavior
    var launchAtLogin: Bool
    var showInDock: Bool

    /// When enabled, GitHub connectivity alerts are sent only inside the window below.
    var quietHoursEnabled: Bool = true
    /// Minutes from midnight (inclusive) when connectivity alerts may start. Default 08:00.
    var quietHoursStartMinutes: Int = 8 * 60
    /// Minutes from midnight (exclusive) when connectivity alerts stop. Default 20:00.
    var quietHoursEndMinutes: Int = 20 * 60
    
    // Defaults
    static let `default` = AppSettings(
        telegramBotToken: nil,
        telegramChatId: nil,
        telegramNotificationsEnabled: false,
        teamsWebhookUrl: nil,
        teamsNotificationsEnabled: false,
        nativeNotificationsEnabled: true,
        notifyOnSuccess: true,
        notifyOnFailure: true,
        launchAtLogin: false,
        showInDock: false,
        quietHoursEnabled: true,
        quietHoursStartMinutes: 8 * 60,
        quietHoursEndMinutes: 20 * 60
    )

    /// Connectivity alerts (GitHub/VPN down and recovery) respect the do-not-disturb window.
    func allowsConnectivityAlerts(at date: Date = Date(), calendar: Calendar = .current) -> Bool {
        AlertWindow.allows(
            enabled: quietHoursEnabled,
            startMinutes: quietHoursStartMinutes,
            endMinutes: quietHoursEndMinutes,
            nowMinutes: AlertWindow.minutes(from: date, calendar: calendar)
        )
    }
}

/// Decides whether a connectivity alert may be sent.
/// The window is when alerts are allowed: from `startMinutes` inclusive until `endMinutes` exclusive.
/// If start is after end, the window crosses midnight. If they are equal, alerts stay on all day.
enum AlertWindow {
    static func minutes(from date: Date, calendar: Calendar = .current) -> Int {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }

    static func allows(enabled: Bool, startMinutes: Int, endMinutes: Int, nowMinutes: Int) -> Bool {
        guard enabled else { return true }
        let start = normalize(startMinutes)
        let end = normalize(endMinutes)
        let now = normalize(nowMinutes)
        if start == end { return true }
        if start < end {
            return now >= start && now < end
        }
        return now >= start || now < end
    }

    private static func normalize(_ minutes: Int) -> Int {
        ((minutes % 1440) + 1440) % 1440
    }
}

extension AppSettings {
    private enum CodingKeys: String, CodingKey {
        case telegramBotToken
        case telegramChatId
        case telegramNotificationsEnabled
        case teamsWebhookUrl
        case teamsNotificationsEnabled
        case nativeNotificationsEnabled
        case notifyOnSuccess
        case notifyOnFailure
        case launchAtLogin
        case showInDock
        case quietHoursEnabled
        case quietHoursStartMinutes
        case quietHoursEndMinutes
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            telegramBotToken: try container.decodeIfPresent(String.self, forKey: .telegramBotToken),
            telegramChatId: try container.decodeIfPresent(String.self, forKey: .telegramChatId),
            telegramNotificationsEnabled: try container.decodeIfPresent(Bool.self, forKey: .telegramNotificationsEnabled) ?? false,
            teamsWebhookUrl: try container.decodeIfPresent(String.self, forKey: .teamsWebhookUrl),
            teamsNotificationsEnabled: try container.decodeIfPresent(Bool.self, forKey: .teamsNotificationsEnabled) ?? false,
            nativeNotificationsEnabled: try container.decodeIfPresent(Bool.self, forKey: .nativeNotificationsEnabled) ?? true,
            notifyOnSuccess: try container.decodeIfPresent(Bool.self, forKey: .notifyOnSuccess) ?? true,
            notifyOnFailure: try container.decodeIfPresent(Bool.self, forKey: .notifyOnFailure) ?? true,
            launchAtLogin: try container.decodeIfPresent(Bool.self, forKey: .launchAtLogin) ?? false,
            showInDock: try container.decodeIfPresent(Bool.self, forKey: .showInDock) ?? false,
            quietHoursEnabled: try container.decodeIfPresent(Bool.self, forKey: .quietHoursEnabled) ?? true,
            quietHoursStartMinutes: try container.decodeIfPresent(Int.self, forKey: .quietHoursStartMinutes) ?? (8 * 60),
            quietHoursEndMinutes: try container.decodeIfPresent(Int.self, forKey: .quietHoursEndMinutes) ?? (20 * 60)
        )
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(telegramBotToken, forKey: .telegramBotToken)
        try container.encodeIfPresent(telegramChatId, forKey: .telegramChatId)
        try container.encode(telegramNotificationsEnabled, forKey: .telegramNotificationsEnabled)
        try container.encodeIfPresent(teamsWebhookUrl, forKey: .teamsWebhookUrl)
        try container.encode(teamsNotificationsEnabled, forKey: .teamsNotificationsEnabled)
        try container.encode(nativeNotificationsEnabled, forKey: .nativeNotificationsEnabled)
        try container.encode(notifyOnSuccess, forKey: .notifyOnSuccess)
        try container.encode(notifyOnFailure, forKey: .notifyOnFailure)
        try container.encode(launchAtLogin, forKey: .launchAtLogin)
        try container.encode(showInDock, forKey: .showInDock)
        try container.encode(quietHoursEnabled, forKey: .quietHoursEnabled)
        try container.encode(quietHoursStartMinutes, forKey: .quietHoursStartMinutes)
        try container.encode(quietHoursEndMinutes, forKey: .quietHoursEndMinutes)
    }
}

// MARK: - Settings Manager
class SettingsManager: ObservableObject {
    static let shared = SettingsManager()
    
    private let userDefaults = UserDefaults.standard
    private let settingsKey = "GitPilotSettings"
    
    @Published var settings: AppSettings {
        didSet {
            save()
        }
    }
    
    private init() {
        self.settings = SettingsManager.load()
    }
    
    private static func load() -> AppSettings {
        guard let data = UserDefaults.standard.data(forKey: "GitPilotSettings"),
              let settings = try? JSONDecoder().decode(AppSettings.self, from: data) else {
            return .default
        }
        return settings
    }
    
    private func save() {
        guard let data = try? JSONEncoder().encode(settings) else { return }
        userDefaults.set(data, forKey: settingsKey)
    }
    
    // Convenience accessors
    var telegramConfigured: Bool {
        guard let token = settings.telegramBotToken, !token.isEmpty,
              let chatId = settings.telegramChatId, !chatId.isEmpty else {
            return false
        }
        return true
    }
    
    var teamsConfigured: Bool {
        guard let url = settings.teamsWebhookUrl, !url.isEmpty else {
            return false
        }
        return true
    }
}

// MARK: - White Label Configuration
struct WhiteLabelConfig {
    static let appName = "GitPilot"
    static let appVersion = "1.0.0"
    static let appDescription = "Git Monitor & Build Runner"
    static let githubUrl = "https://github.com/yourusername/GitPilot"
    static let supportEmail = "support@example.com"
}
