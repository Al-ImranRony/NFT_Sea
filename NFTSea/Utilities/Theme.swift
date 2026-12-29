import UIKit

/// The colors and fonts the storyboard screens use, for the screens built in code.
enum Theme {
    static let background = UIColor(red: 31/255, green: 27/255, blue: 49/255, alpha: 1)
    static let field = UIColor.white.withAlphaComponent(0.1)
    static let accent = UIColor(red: 122/255, green: 54/255, blue: 247/255, alpha: 1)
    static let secondaryText = UIColor(white: 0.78, alpha: 1)

    static func font(_ size: CGFloat, bold: Bool = false) -> UIFont {
        let font = UIFont(name: bold ? "SourceSansPro-SemiBold" : "SourceSansPro-Regular", size: size) ?? .systemFont(ofSize: size)
        return UIFontMetrics.default.scaledFont(for: font)
    }

    static func label(_ text: String, size: CGFloat, bold: Bool = false, color: UIColor = .white) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = font(size, bold: bold)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = color
        label.numberOfLines = 0
        return label
    }

    static func button(_ title: String, filled: Bool = true) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title, for: .normal)
        button.titleLabel?.font = font(17, bold: true)
        button.titleLabel?.adjustsFontForContentSizeCategory = true
        button.setTitleColor(.white, for: .normal)
        button.setTitleColor(UIColor.white.withAlphaComponent(0.4), for: .disabled)
        button.backgroundColor = filled ? accent : field
        button.layer.cornerRadius = 25
        button.heightAnchor.constraint(greaterThanOrEqualToConstant: 50).isActive = true
        return button
    }
}

extension UIViewController {
    func showMessage(_ title: String, _ message: String, then action: (() -> Void)? = nil) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in action?() })
        present(alert, animated: true)
    }
}

extension UIView {
    /// Fills the view with a vertical stack that scrolls when large text makes it too tall.
    func addScrollingStack(_ stack: UIStackView) {
        let scrollView = UIScrollView()
        scrollView.keyboardDismissMode = .interactive
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        stack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(stack)
        addSubview(scrollView)
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: keyboardLayoutGuide.topAnchor),
            stack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 24),
            stack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -24),
            stack.leadingAnchor.constraint(equalTo: readableContentGuide.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: readableContentGuide.trailingAnchor),
        ])
    }
}
