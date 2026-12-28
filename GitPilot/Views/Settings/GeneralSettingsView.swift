//
//  GeneralSettingsView.swift
//  GitPilot
//
//  Created with ❤️ for the open-source community
//  Licensed under MIT License
//

import SwiftUI
import ServiceManagement

/// General settings tab
struct GeneralSettingsView: View {
    @ObservedObject private var settingsManager = SettingsManager.shared
    @ObservedObject var loc = LocalizationManager.shared
    
    @State private var notificationsPermissionGranted = false
    
    var body: some View {
        Form {
            Section(loc.string("settings.notifications")) {
                Toggle(loc.string("settings.nativeNotifications"), isOn: $settingsManager.settings.nativeNotificationsEnabled)
                
                if settingsManager.settings.nativeNotificationsEnabled {
                    Toggle(loc.string("settings.notifySuccess"), isOn: $settingsManager.settings.notifyOnSuccess)
                    Toggle(loc.string("settings.notifyFailure"), isOn: $settingsManager.settings.notifyOnFailure)
                    
                    if !notificationsPermissionGranted {
                        HStack {
                            Image(systemName: "exclamationmark.triangle")
                                .foregroundStyle(.orange)
                            
                            Text(loc.string("settings.permissionRequired"))
                                .font(.caption)
                            
                            Spacer()
                            
                            Button(loc.string("settings.requestPermission")) {
                                requestNotificationPermission()
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }
                    }
                }
            }

            Section {
                Toggle(loc.string("settings.quietHours"), isOn: $settingsManager.settings.quietHoursEnabled)

                if settingsManager.settings.quietHoursEnabled {
                    DatePicker(
                        loc.string("settings.quietHoursStart"),
                        selection: minutesBinding(\.quietHoursStartMinutes),
                        displayedComponents: .hourAndMinute
                    )
                    DatePicker(
                        loc.string("settings.quietHoursEnd"),
                        selection: minutesBinding(\.quietHoursEndMinutes),
                        displayedComponents: .hourAndMinute
                    )

                    if settingsManager.settings.quietHoursStartMinutes != settingsManager.settings.quietHoursEndMinutes,
                       settingsManager.settings.quietHoursStartMinutes > settingsManager.settings.quietHoursEndMinutes {
                        Text(loc.string("settings.quietHoursOvernight"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Text(
                        settingsManager.settings.allowsConnectivityAlerts()
                            ? loc.string("settings.quietHoursActive")
                            : loc.string("settings.quietHoursSilent")
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            } header: {
                Text(loc.string("settings.quietHours"))
            } footer: {
                Text(loc.string("settings.quietHoursHelp"))
            }
            
            Section(loc.string("settings.appBehavior")) {
                Toggle(loc.string("settings.launchAtLogin"), isOn: $settingsManager.settings.launchAtLogin)
                    .onChange(of: settingsManager.settings.launchAtLogin) { _, newValue in
                        updateLaunchAtLogin(newValue)
                    }
                
                Toggle(loc.string("settings.showInDock"), isOn: $settingsManager.settings.showInDock)
                    .onChange(of: settingsManager.settings.showInDock) { _, newValue in
                        updateDockVisibility(newValue)
                    }
                    .help(loc.string("settings.showInDockHelp"))
            }
            
            Section {
                HStack {
                    Text(loc.string("settings.checkUpdates"))
                    Spacer()
                    Button(loc.string("action.checkNow")) {
                        // TODO: Implement update checking
                    }
                    .disabled(true)
                }
            }
        }
        .formStyle(.grouped)
        .onAppear {
            checkNotificationPermission()
        }
    }
    
    // MARK: - Quiet hours

    private func minutesBinding(_ keyPath: WritableKeyPath<AppSettings, Int>) -> Binding<Date> {
        Binding(
            get: {
                let minutes = settingsManager.settings[keyPath: keyPath]
                return Calendar.current.date(
                    from: DateComponents(hour: minutes / 60, minute: minutes % 60)
                ) ?? Date()
            },
            set: { newDate in
                let parts = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                settingsManager.settings[keyPath: keyPath] = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
            }
        )
    }

    // MARK: - Notifications
    
    private func checkNotificationPermission() {
        Task {
            notificationsPermissionGranted = await NotificationService.shared.isAuthorized()
        }
    }
    
    private func requestNotificationPermission() {
        Task {
            notificationsPermissionGranted = await NotificationService.shared.requestPermission()
        }
    }
    
    // MARK: - Launch at Login
    
    private func updateLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            print("Failed to update launch at login: \(error)")
        }
    }
    
    // MARK: - Dock Visibility
    
    private func updateDockVisibility(_ showInDock: Bool) {
        if showInDock {
            NSApp.setActivationPolicy(.regular)
        } else {
            NSApp.setActivationPolicy(.accessory)
        }
    }
}

#Preview {
    GeneralSettingsView()
        .frame(width: 450, height: 460)
}
