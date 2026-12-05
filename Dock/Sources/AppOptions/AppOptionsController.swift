//
//  AppOptionsController.swift
//  Dock
//
//  Long-press menu for app items: Quit / Force Quit / Show all windows / close.
//  Built entirely in code (dark card, colored buttons), no nib involved.
//

import Foundation
import PockKit
import os

class AppOptionsController: PKTouchBarController {

	// MARK: Identifiers

	private let closeIdentifier      = NSTouchBarItem.Identifier("AppOptions.close")
	private let titleIdentifier      = NSTouchBarItem.Identifier("AppOptions.title")
	private let showWindowsIdentifier = NSTouchBarItem.Identifier("AppOptions.showWindows")
	private let flexibleIdentifier   = NSTouchBarItem.Identifier("AppOptions.flexible")
	private let forceQuitIdentifier  = NSTouchBarItem.Identifier("AppOptions.forceQuit")
	private let quitIdentifier       = NSTouchBarItem.Identifier("AppOptions.quit")
	private var itemsByIdentifier: [NSTouchBarItem.Identifier: NSTouchBarItem] = [:]

	// MARK: Core

	private(set) var item: DockItem?
	private var didCallWillClose: Bool = false

	// MARK: Load

	/// Builds the menu programmatically for the given item.
	static func load(item: DockItem) -> AppOptionsController {
		let controller = AppOptionsController()
		controller.item = item
		controller.buildMenu()
		return controller
	}

	// MARK: Initialisers

	required init?(coder: NSCoder) {
		super.init(coder: coder)
	}

	required init() {
		super.init()
	}

	// MARK: Menu construction

	/// Programmatically builds the menu's touch bar. Also used by the synthetic test.
	@objc func buildMenu() {
		let touchBar = NSTouchBar()
		touchBar.delegate = self
		var identifiers: [NSTouchBarItem.Identifier] = []

		/// Close button (cross)
		itemsByIdentifier[closeIdentifier] = makeButton(identifier: closeIdentifier,
														title: "",
														symbol: "xmark",
														tint: .white,
														tag: 0,
														width: 28,
														action: #selector(willClose(_:)))
		identifiers.append(closeIdentifier)

		/// Title: "AppName · Options"
		itemsByIdentifier[titleIdentifier] = makeTitleItem(identifier: titleIdentifier,
														   appName: item?.name ?? "<unknown>")
		identifiers.append(titleIdentifier)

		/// Show all windows
		itemsByIdentifier[showWindowsIdentifier] = makeButton(identifier: showWindowsIdentifier,
															  title: "Show all windows",
															  symbol: "macwindow.on.rectangle",
															  tint: .linkColor,
															  tag: 0,
															  width: 130,
															  action: #selector(showAllWindows(_:)))
		identifiers.append(showWindowsIdentifier)

		/// Flexible space
		let space = NSCustomTouchBarItem(identifier: flexibleIdentifier)
		space.view = NSView()
		space.customizationLabel = "space"
		itemsByIdentifier[flexibleIdentifier] = space
		identifiers.append(flexibleIdentifier)

		/// Force Quit (red, tag = 1)
		itemsByIdentifier[forceQuitIdentifier] = makeButton(identifier: forceQuitIdentifier,
															title: "Force Quit",
															symbol: "xmark.octagon.fill",
															tint: .systemRed,
															tag: 1,
															width: 105,
															action: #selector(quitApplication(_:)))
		identifiers.append(forceQuitIdentifier)

		/// Quit (orange)
		itemsByIdentifier[quitIdentifier] = makeButton(identifier: quitIdentifier,
													   title: "Quit",
													   symbol: nil,
													   tint: .systemOrange,
													   tag: 0,
													   width: 70,
													   action: #selector(quitApplication(_:)))
		identifiers.append(quitIdentifier)

		var templateItems: Set<NSTouchBarItem> = []
		for identifier in identifiers {
			if let item = itemsByIdentifier[identifier] {
				templateItems.insert(item)
			}
		}
		touchBar.templateItems = templateItems
		touchBar.defaultItemIdentifiers = identifiers
		self.touchBar = touchBar
	}

	private func makeButton(identifier: NSTouchBarItem.Identifier,
							title: String,
							symbol: String?,
							tint: NSColor,
							tag: Int,
							width: CGFloat,
							action: Selector) -> NSCustomTouchBarItem {
		let button: NSButton
		if let symbol = symbol, let image = NSImage(systemSymbolName: symbol, accessibilityDescription: title) {
			if title.isEmpty {
				button = NSButton(image: image, target: self, action: action)
			}else {
				button = NSButton(title: title, image: image, target: self, action: action)
			}
		}else {
			button = NSButton(title: title, target: self, action: action)
		}
		button.bezelStyle = .rounded
		button.contentTintColor = tint
		button.tag = tag
		let item = NSCustomTouchBarItem(identifier: identifier)
		item.view = button
		item.customizationLabel = title
		return item
	}

	private func makeTitleItem(identifier: NSTouchBarItem.Identifier, appName: String) -> NSCustomTouchBarItem {
		let stack = NSStackView(views: [
			self.makeLabel(text: appName, color: .white, size: 15, weight: .semibold),
			self.makeLabel(text: "Options", color: NSColor.white.withAlphaComponent(0.5), size: 15, weight: .regular)
		])
		stack.orientation = .horizontal
		stack.spacing = 5
		stack.alignment = .centerY
		let item = NSCustomTouchBarItem(identifier: identifier)
		item.view = stack
		item.customizationLabel = "title"
		return item
	}

	private func makeLabel(text: String, color: NSColor, size: CGFloat, weight: NSFont.Weight) -> NSTextField {
		let label = NSTextField(labelWithString: text)
		label.font = NSFont.systemFont(ofSize: size, weight: weight)
		label.textColor = color
		return label
	}

	// MARK: Lifecycle

	override func present() {
		os_log("[Dock][AppOptions] menu presented for: `%{public}@`", log: dockLongPressLog, type: .default, item?.name ?? "<unknown>")
		super.present()
	}

	// MARK: Actions

	/// Quit / Force Quit (the Force Quit button carries tag = 1).
	@objc func quitApplication(_ sender: NSButton?) {
		let force = sender?.tag == 1
		os_log("[Dock][AppOptions] quitApplication: `%{public}@` (force: %{public}@)", log: dockLongPressLog, type: .default, item?.name ?? "<unknown>", force ? "yes" : "no")
		quitApplication(force: force)
		willClose(sender)
	}

	private func quitApplication(force: Bool) {
		guard let identifier = item?.bundleIdentifier else { return }
		let apps = NSRunningApplication.runningApplications(withBundleIdentifier: identifier)
		guard apps.isEmpty == false else { return }
		for app in apps {
			if force {
				kill(app.processIdentifier, SIGKILL)
			}else {
				app.terminate()
			}
		}
	}

	/// Show all app windows (App Expose), reusing the existing controller.
	@objc func showAllWindows(_ sender: Any?) {
		os_log("[Dock][AppOptions] showAllWindows: `%{public}@`", log: dockLongPressLog, type: .default, item?.name ?? "<unknown>")
		guard let item = item, let identifier = item.bundleIdentifier,
			  let app = NSRunningApplication.runningApplications(withBundleIdentifier: identifier).first else {
			willClose(sender)
			return
		}
		let windows = PockDockHelper().getWindowsOfApp(app.processIdentifier) as NSArray?
		if let windows = windows as? [AppExposeItem], windows.isEmpty == false {
			let controller: AppExposeController = AppExposeController.load()
			controller.set(app: app)
			controller.set(elements: windows)
			controller.pushOnMainNavigationController()
		}
		willClose(sender)
	}

	/// Close the menu.
	@objc func willClose(_ sender: Any?) {
		guard didCallWillClose == false else { return }
		didCallWillClose = true
		os_log("[Dock][AppOptions] willClose", log: dockLongPressLog, type: .default)
		DispatchQueue.main.async { [weak self] in
			self?.navigationController?.popToRootController()
		}
	}

}

// MARK: NSTouchBarDelegate (conformance inherited from PKTouchBarController)

extension AppOptionsController {

	func touchBar(_ touchBar: NSTouchBar, makeItemForIdentifier identifier: NSTouchBarItem.Identifier) -> NSTouchBarItem? {
		return itemsByIdentifier[identifier]
	}

}
