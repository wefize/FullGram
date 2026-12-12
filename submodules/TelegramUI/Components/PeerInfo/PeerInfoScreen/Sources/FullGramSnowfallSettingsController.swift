import UIKit
import Display
import TelegramCore

final class FullGramSnowfallSettingsController: UITableViewController {
    private typealias Setting = FullGramSnowfallView.Setting
    private let densityLabel = UILabel()
    private let densitySlider = UISlider()

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Снегопад"
        if FullGramExtras.shared.oledMode {
            tableView.backgroundColor = .black
            tableView.tintColor = UIColor(rgb: 0x9736F7)
            let appearance = UINavigationBarAppearance()
            appearance.configureWithOpaqueBackground()
            appearance.backgroundColor = .black
            appearance.shadowColor = .clear
            navigationItem.standardAppearance = appearance
            navigationItem.scrollEdgeAppearance = appearance
        }
        if FullGramExtras.shared.hideListSeparators {
            tableView.separatorStyle = .none
        }
        navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .done, target: self, action: #selector(close))
        densitySlider.maximumValue = 100
        densitySlider.value = Float(Setting.density.value)
        densitySlider.accessibilityLabel = "Плотность"
        densitySlider.addTarget(self, action: #selector(changeDensity), for: .valueChanged)
        densityLabel.textColor = view.tintColor
        updateDensityLabel()
    }

    @objc private func close() { dismiss(animated: true) }

    private func updateDensityLabel() {
        let value = "\(Setting.density.value) %"
        densityLabel.text = value
        densitySlider.accessibilityValue = value
        densityLabel.sizeToFit()
    }

    @objc private func changeDensity() {
        Setting.density.set(Int(densitySlider.value.rounded()))
        updateDensityLabel()
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { 5 }

    override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        return "Снег идёт над шапкой списка чатов и за сообщениями. При энергосбережении или уменьшении движения снегопад останавливается."
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
        cell.selectionStyle = .none
        if FullGramExtras.shared.oledMode {
            var background = UIBackgroundConfiguration.listGroupedCell()
            background.backgroundColor = UIColor(rgb: 0x0E0E0E)
            cell.backgroundConfiguration = background
        }
        if indexPath.row == 3 {
            cell.contentView.addSubview(densitySlider)
            densitySlider.translatesAutoresizingMaskIntoConstraints = false
            let margins = cell.contentView.layoutMarginsGuide
            NSLayoutConstraint.activate([
                densitySlider.leadingAnchor.constraint(equalTo: margins.leadingAnchor),
                densitySlider.trailingAnchor.constraint(equalTo: margins.trailingAnchor),
                densitySlider.centerYAnchor.constraint(equalTo: cell.contentView.centerYAnchor)
            ])
            return cell
        }
        let titles = ["Снегопад", "Что падает", "Плотность", "", "Не показывать в чатах"]
        var content = cell.defaultContentConfiguration()
        content.text = titles[indexPath.row]
        cell.contentConfiguration = content
        switch indexPath.row {
        case 0, 4:
            let setting: Setting = indexPath.row == 0 ? .enabled : .hideInChats
            let control = UISwitch()
            control.isOn = setting.value != 0
            control.accessibilityLabel = titles[indexPath.row]
            control.addAction(UIAction { [weak control] _ in
                setting.set(control?.isOn == true ? 1 : 0)
            }, for: .valueChanged)
            cell.accessoryView = control
        case 1:
            let button = UIButton(type: .system)
            let titles = ["Снег", "Звёзды"]
            button.setTitle(titles[Setting.stars.value == 0 ? 0 : 1], for: .normal)
            button.menu = UIMenu(children: titles.enumerated().map { index, title in
                UIAction(title: title, state: Setting.stars.value == index ? .on : .off) { [weak self] _ in
                    Setting.stars.set(index)
                    self?.tableView.reloadRows(at: [indexPath], with: .none)
                }
            })
            button.showsMenuAsPrimaryAction = true
            button.sizeToFit()
            cell.accessoryView = button
        default:
            cell.accessoryView = densityLabel
        }
        return cell
    }
}
