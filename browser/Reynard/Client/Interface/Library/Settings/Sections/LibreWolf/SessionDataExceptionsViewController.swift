//
//  SessionDataExceptionsViewController.swift
//  LibreWolf
//

import UIKit

/// Websites whose cookies and site data survive between sessions.
final class SessionDataExceptionsViewController: SettingsTableViewController {
    private var exceptions: [String] {
        get { Prefs.LibreWolfSettings.sessionDataExceptions }
        set { Prefs.LibreWolfSettings.sessionDataExceptions = newValue }
    }
    
    init() {
        super.init(style: .insetGrouped)
        title = "Exceptions"
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.largeTitleDisplayMode = .never
    }
    
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return exceptions.count + 1
    }
    
    override func numberOfSections(in tableView: UITableView) -> Int {
        return 1
    }
    
    override func sectionText(for section: Int) -> SettingsSectionText {
        return SettingsSectionText(footerTitle: "Cookies and site data for these websites and their subdomains are kept.")
    }
    
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let exception = exceptions[safe: indexPath.row] else {
            return SettingsViewUtils.actionCell(title: "Add Website…", tintColor: view.tintColor)
        }
        
        let cell = SettingsTableViewCell(style: .default, reuseIdentifier: nil)
        cell.textLabel?.text = exception
        cell.selectionStyle = .none
        return cell
    }
    
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        if indexPath.row == exceptions.count {
            promptForWebsite()
        }
    }
    
    override func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool {
        return indexPath.row < exceptions.count
    }
    
    override func tableView(
        _ tableView: UITableView,
        commit editingStyle: UITableViewCell.EditingStyle,
        forRowAt indexPath: IndexPath
    ) {
        guard editingStyle == .delete, exceptions.indices.contains(indexPath.row) else {
            return
        }
        
        exceptions.remove(at: indexPath.row)
        tableView.deleteRows(at: [indexPath], with: .automatic)
    }
    
    private func promptForWebsite() {
        let alert = UIAlertController(title: "Add Website", message: nil, preferredStyle: .alert)
        alert.addTextField { textField in
            textField.placeholder = "example.com"
            textField.keyboardType = .URL
            textField.autocapitalizationType = .none
            textField.autocorrectionType = .no
        }
        alert.addAction(UIAlertAction(title: NSLocalizedString("Cancel", comment: ""), style: .cancel))
        alert.addAction(UIAlertAction(title: "Add", style: .default) { [weak self, weak alert] _ in
            self?.addException(alert?.textFields?.first?.text ?? "")
        })
        present(alert, animated: true)
    }
    
    private func addException(_ input: String) {
        guard let exception = SessionDataCleaner.normalizedException(from: input) else {
            let alert = UIAlertController(title: "Not a website address", message: "Enter an address such as example.com.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: NSLocalizedString("OK", comment: ""), style: .default))
            present(alert, animated: true)
            return
        }
        
        guard !exceptions.contains(exception) else {
            return
        }
        
        exceptions = (exceptions + [exception]).sorted()
        tableView.reloadData()
    }
}
