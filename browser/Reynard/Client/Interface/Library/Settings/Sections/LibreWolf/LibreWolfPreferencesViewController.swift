//
//  LibreWolfPreferencesViewController.swift
//  LibreWolf
//

import UIKit

/// The counterpart of the LibreWolf pane in the desktop settings.
final class LibreWolfPreferencesViewController: SettingsTableViewController {
    private enum Section: CaseIterable {
        case sessionData
        case fingerprinting
        case networking
        
        var rows: [Row] {
            switch self {
            case .sessionData: return [.clearsSessionData, .exceptions]
            case .fingerprinting: return [.resistsFingerprinting, .letterboxing, .webGL]
            case .networking: return [.crossOriginReferrers, .ipv6]
            }
        }
        
        var text: SettingsSectionText {
            switch self {
            case .sessionData:
                return SettingsSectionText(
                    headerTitle: "Cookies and Site Data",
                    footerTitle: "Cleared the next time LibreWolf starts, before any page loads. You will be signed out of websites that are not exceptions. History, bookmarks and add-on settings are kept."
                )
            case .fingerprinting:
                return SettingsSectionText(
                    headerTitle: "Fingerprinting",
                    footerTitle: "ResistFingerprinting makes your browser look like many others. Websites will see UTC as your time zone and a light theme. Letterboxing adds margins around pages to hide your window size."
                )
            case .networking:
                return SettingsSectionText(
                    headerTitle: "Networking",
                    footerTitle: "Limiting cross-origin referrers can break some websites."
                )
            }
        }
    }
    
    private enum Row {
        case clearsSessionData
        case exceptions
        case resistsFingerprinting
        case letterboxing
        case webGL
        case crossOriginReferrers
        case ipv6
        
        var title: String {
            switch self {
            case .clearsSessionData: return "Clear Between Sessions"
            case .exceptions: return "Exceptions"
            case .resistsFingerprinting: return "ResistFingerprinting"
            case .letterboxing: return "Letterboxing"
            case .webGL: return "WebGL"
            case .crossOriginReferrers: return "Limit Cross-Origin Referrers"
            case .ipv6: return "IPv6"
            }
        }
        
        var isOn: Bool {
            get {
                let settings = Prefs.LibreWolfSettings.self
                switch self {
                case .clearsSessionData: return settings.clearsSessionData
                case .exceptions: return false
                case .resistsFingerprinting: return settings.resistsFingerprinting
                case .letterboxing: return settings.usesLetterboxing
                case .webGL: return settings.webGLEnabled
                case .crossOriginReferrers: return settings.limitsCrossOriginReferrers
                case .ipv6: return settings.ipv6Enabled
                }
            }
            nonmutating set {
                switch self {
                case .clearsSessionData: Prefs.LibreWolfSettings.clearsSessionData = newValue
                case .exceptions: break
                case .resistsFingerprinting: Prefs.LibreWolfSettings.resistsFingerprinting = newValue
                case .letterboxing: Prefs.LibreWolfSettings.usesLetterboxing = newValue
                case .webGL: Prefs.LibreWolfSettings.webGLEnabled = newValue
                case .crossOriginReferrers: Prefs.LibreWolfSettings.limitsCrossOriginReferrers = newValue
                case .ipv6: Prefs.LibreWolfSettings.ipv6Enabled = newValue
                }
            }
        }
    }
    
    init() {
        super.init(style: .insetGrouped)
        title = "LibreWolf"
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.largeTitleDisplayMode = .never
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        tableView.reloadData()
    }
    
    override func numberOfSections(in tableView: UITableView) -> Int {
        return Section.allCases.count
    }
    
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return Section.allCases[section].rows.count
    }
    
    override func sectionText(for section: Int) -> SettingsSectionText {
        return Section.allCases[section].text
    }
    
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let row = Section.allCases[indexPath.section].rows[indexPath.row]
        if case .exceptions = row {
            let cell = SettingsTableViewCell(style: .value1, reuseIdentifier: nil)
            cell.textLabel?.text = row.title
            cell.detailTextLabel?.text = "\(Prefs.LibreWolfSettings.sessionDataExceptions.count)"
            cell.accessoryType = .disclosureIndicator
            return cell
        }
        
        let cell = SettingsTableViewCell(style: .default, reuseIdentifier: nil)
        cell.textLabel?.text = row.title
        cell.selectionStyle = .none
        let toggle = SettingSwitch { row.isOn = $0 }
        toggle.isOn = row.isOn
        toggle.accessibilityLabel = row.title
        cell.accessoryView = toggle
        return cell
    }
    
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        defer { tableView.deselectRow(at: indexPath, animated: true) }
        guard case .exceptions = Section.allCases[indexPath.section].rows[indexPath.row] else {
            return
        }
        
        navigationController?.pushViewController(SessionDataExceptionsViewController(), animated: true)
    }
}

private final class SettingSwitch: UISwitch {
    private let onChange: (Bool) -> Void
    
    init(onChange: @escaping (Bool) -> Void) {
        self.onChange = onChange
        super.init(frame: .zero)
        addTarget(self, action: #selector(valueDidChange), for: .valueChanged)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    @objc private func valueDidChange() {
        onChange(isOn)
        LibreWolfPolicyController.apply()
    }
}
