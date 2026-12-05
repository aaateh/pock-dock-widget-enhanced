//
//  BadgeView.swift
//  Dock
//
//  Red notification badge with a counter, mirroring the real Dock's badge
//  (the value comes from the app itself via the Dock's AX status label).
//

import Foundation
import TinyConstraints
import os

class BadgeView: NSView {

	// MARK: UI

	private let label: NSTextField = {
		let label = NSTextField(labelWithString: "")
		label.font = NSFont.systemFont(ofSize: 12, weight: .bold)
		label.textColor = .white
		label.alignment = .center
		return label
	}()

	// MARK: Initialiser

	override init(frame frameRect: NSRect) {
		super.init(frame: NSRect(x: 0, y: 0, width: 15, height: 15))
		self.wantsLayer = true
		self.layer?.backgroundColor = NSColor.systemRed.cgColor
		self.addSubview(label)
		label.edgesToSuperview(insets: TinyEdgeInsets(top: 0, left: 4, bottom: 0, right: 4))
		label.centerYToSuperview()
	}

	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}

	// MARK: Layout

	override func layout() {
		super.layout()
		layer?.cornerRadius = bounds.height > 0 ? bounds.height / 2 : 7.5
		if label.stringValue.isEmpty == false {
			os_log("[Dock][Badge] layout frame: %{public}@ (visible: %{public}@)", log: dockLongPressLog, type: .default, NSStringFromRect(bounds), label.stringValue.isEmpty ? "no" : "yes")
		}
	}

	// MARK: Value

	func set(value: String?) {
		label.stringValue = value ?? ""
		needsLayout = true
	}

}
