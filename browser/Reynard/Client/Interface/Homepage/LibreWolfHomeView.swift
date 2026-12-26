//
//  LibreWolfHomeView.swift
//  LibreWolf
//

import UIKit

/// LibreWolf's new tab page: the logo and a search box, and nothing else.
final class LibreWolfHomeView: UIView {
    private enum UX {
        static let logoSize: CGFloat = 64
        static let titleFontSize: CGFloat = 42
        static let logoSpacing: CGFloat = 14
        static let searchBoxTopSpacing: CGFloat = 52
        static let searchBoxHeight: CGFloat = 52
        static let searchBoxWidth: CGFloat = 506
        static let horizontalInset: CGFloat = 24
        static let searchBoxInset: CGFloat = 18
        static let verticalPosition: CGFloat = 0.72
    }
    
    var onSearch: (() -> Void)?
    
    private let searchBox = UIButton(type: .custom)
    private let searchLabel = UILabel()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        configure()
        updateSearchLabel()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(updateSearchLabel),
            name: .searchEngineDidChange,
            object: nil
        )
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // Everything but the search box lets touches through to the page behind.
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let hitView = super.hitTest(point, with: event)
        return hitView === searchBox ? hitView : nil
    }
    
    private func configure() {
        let logoView = UIImageView(image: UIImage(named: "librewolf.logo"))
        logoView.contentMode = .scaleAspectFit
        
        let titleLabel = UILabel()
        titleLabel.text = "LibreWolf"
        titleLabel.font = .systemFont(ofSize: UX.titleFontSize, weight: .bold)
        titleLabel.textColor = .label
        
        let brandStack = UIStackView(arrangedSubviews: [logoView, titleLabel])
        brandStack.alignment = .center
        brandStack.spacing = UX.logoSpacing
        brandStack.isUserInteractionEnabled = false
        
        searchBox.backgroundColor = UIColor { traits in
            traits.userInterfaceStyle == .dark ? UIColor(red: 0.14, green: 0.14, blue: 0.16, alpha: 1) : .white
        }
        searchBox.layer.cornerRadius = UX.searchBoxHeight / 2
        searchBox.layer.shadowOpacity = 0.12
        searchBox.layer.shadowRadius = 8
        searchBox.layer.shadowOffset = CGSize(width: 0, height: 2)
        searchBox.addTarget(self, action: #selector(searchTapped), for: .touchUpInside)
        
        searchLabel.font = .preferredFont(forTextStyle: .body)
        searchLabel.textColor = .secondaryLabel
        searchBox.addSubview(searchLabel)
        
        for view in [brandStack, searchBox, searchLabel] {
            view.translatesAutoresizingMaskIntoConstraints = false
        }
        addSubview(brandStack)
        addSubview(searchBox)
        
        let preferredWidth = searchBox.widthAnchor.constraint(equalToConstant: UX.searchBoxWidth)
        preferredWidth.priority = .defaultHigh
        NSLayoutConstraint.activate([
            logoView.widthAnchor.constraint(equalToConstant: UX.logoSize),
            logoView.heightAnchor.constraint(equalToConstant: UX.logoSize),
            brandStack.centerXAnchor.constraint(equalTo: centerXAnchor),
            NSLayoutConstraint(
                item: brandStack, attribute: .centerY, relatedBy: .equal,
                toItem: self, attribute: .centerY, multiplier: UX.verticalPosition, constant: 0
            ),
            
            searchBox.topAnchor.constraint(equalTo: brandStack.bottomAnchor, constant: UX.searchBoxTopSpacing),
            searchBox.centerXAnchor.constraint(equalTo: centerXAnchor),
            searchBox.heightAnchor.constraint(equalToConstant: UX.searchBoxHeight),
            searchBox.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: UX.horizontalInset),
            preferredWidth,
            
            searchLabel.leadingAnchor.constraint(equalTo: searchBox.leadingAnchor, constant: UX.searchBoxInset),
            searchLabel.trailingAnchor.constraint(lessThanOrEqualTo: searchBox.trailingAnchor, constant: -UX.searchBoxInset),
            searchLabel.centerYAnchor.constraint(equalTo: searchBox.centerYAnchor),
        ])
    }
    
    @objc private func updateSearchLabel() {
        let engine = Prefs.SearchSettings.searchEngine
        searchLabel.text = engine == .custom ? "Search the web" : "Search with \(engine.displayName)"
        searchBox.accessibilityLabel = searchLabel.text
    }
    
    @objc private func searchTapped() {
        onSearch?()
    }
}
