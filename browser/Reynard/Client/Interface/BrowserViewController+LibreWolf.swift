//
//  BrowserViewController+LibreWolf.swift
//  LibreWolf
//

import UIKit

extension BrowserViewController {
    // MARK: - uBlock Origin
    
    func openUBlockOrigin() {
        addonPopoverItem = .uBlockOrigin
        guard !addonCoordinator.activateAddon(withID: BundledAddons.uBlockOriginID) else {
            return
        }
        
        addonPopoverItem = nil
        presentSettingsPage(AddonsPreferencesViewController())
    }
    
    /// The toolbar button that asked for the add-on popup about to appear, if any.
    func takeAddonPopoverSourceView() -> UIView? {
        defer {
            addonPopoverItem = nil
        }
        return addonPopoverItem.flatMap(browserChrome.popoverSourceView(for:))
    }
    
    // MARK: - Application Menu
    
    func makeApplicationMenu() -> UIMenu {
        let tabActions = [
            menuAction(NSLocalizedString("New Tab", comment: ""), "reynard.plus.square.on.square") { $0.createNewTab(mode: .regular) },
            menuAction(NSLocalizedString("New Private Tab", comment: ""), "reynard.plus.square.fill.on.square.fill") { $0.createNewTab(mode: .private) },
        ]
        let libraryActions = [
            menuAction(NSLocalizedString("Bookmarks", comment: ""), "reynard.book") { $0.presentLibrary(initialSection: .bookmarks) },
            menuAction(NSLocalizedString("History", comment: ""), "reynard.clock") { $0.presentLibrary(initialSection: .history) },
            menuAction(NSLocalizedString("Downloads", comment: ""), "reynard.arrow.down.circle") { $0.presentLibrary(initialSection: .downloads) },
            menuAction(NSLocalizedString("Add-ons", comment: ""), "reynard.puzzlepiece.extension") { $0.presentSettingsPage(AddonsPreferencesViewController()) },
        ]
        let pageActions = [
            menuAction(NSLocalizedString("Share", comment: ""), "reynard.square.and.arrow.up") { $0.browserChrome.onShare?() },
            menuAction(NSLocalizedString("Find in Page", comment: ""), "reynard.text.page.badge.magnifyingglass") { $0.showFindInPage() },
            menuAction(NSLocalizedString("Page Zoom", comment: ""), "reynard.textformat.size") { $0.showPageZoom() },
        ]
        let settingsActions = [
            menuAction(NSLocalizedString("Clear Browsing Data", comment: ""), "reynard.xmark") { $0.presentSettingsPage(ClearBrowsingDataViewController()) },
            menuAction("LibreWolf", "shield") { $0.presentSettingsPage(LibreWolfPreferencesViewController()) },
            menuAction(NSLocalizedString("Settings", comment: ""), "reynard.gearshape") { $0.presentLibrary(initialSection: .settings) },
        ]
        return UIMenu(title: "", children: [tabActions, libraryActions, pageActions, settingsActions].map {
            UIMenu(title: "", options: .displayInline, children: $0)
        })
    }
    
    private func menuAction(
        _ title: String,
        _ imageName: String,
        handler: @escaping (BrowserViewController) -> Void
    ) -> UIAction {
        let image = UIImage(named: imageName) ?? UIImage(systemName: imageName)
        return UIAction(title: title, image: image) { [weak self] _ in
            guard let self else {
                return
            }
            handler(self)
        }
    }
    
    private func presentSettingsPage(_ viewController: UIViewController) {
        viewController.navigationItem.leftBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .done,
            target: self,
            action: #selector(dismissSettingsPage)
        )
        presentContentModal(viewController)
    }
    
    @objc private func dismissSettingsPage() {
        dismiss(animated: true)
    }
}
