//
//  DockScrubber.swift
//  Dock
//
//  `NSScrubber` subclass with long-press support.
//  Touch events are usually delivered to the hit-test view (DockItemView), which
//  forwards them here; an NSPressGestureRecognizer is also attached as a fallback.
//  After a long press, a normal selection is suppressed once
//  (`[Dock][Scrubber] Avoid normal press in favor of long press.`).
//

import Foundation
import AppKit
import os

let dockLongPressLog = OSLog(subsystem: "com.pigigaldi.pock.Dock", category: "DockLongPress")

class DockScrubber: NSScrubber {

	// MARK: Core

	/// Delay before the long-press handler is triggered.
	var longPressDelay: TimeInterval = 0.5

	/// Whether the long-press handler was triggered for the current touch.
	private(set) var didCallLongPressHandler: Bool = false

	/// Called when a long press is triggered, with the touch location in the scrubber's coordinates.
	var didLongPressAtLocation: ((NSPoint) -> Void)?

	private var initialLocation: NSPoint?

	// MARK: Initialiser

	override init(frame frameRect: NSRect) {
		super.init(frame: frameRect)
		let pressRecognizer = NSPressGestureRecognizer(target: self, action: #selector(handlePressGesture(_:)))
		pressRecognizer.minimumPressDuration = longPressDelay
		pressRecognizer.allowedTouchTypes = [NSTouch.TouchTypeMask.direct]
		self.addGestureRecognizer(pressRecognizer)
	}

	required init(coder: NSCoder) {
		super.init(coder: coder)
	}

	// MARK: Touch handling (forwarded from DockItemView)

	func handleTouchBegan(at pointInSender: NSPoint, from view: NSView) {
		initialLocation = view.convert(pointInSender, to: self)
		didCallLongPressHandler = false
		NSObject.cancelPreviousPerformRequests(withTarget: self, selector: #selector(_didTriggerLongPressGestureRecognizer), object: nil)
		perform(#selector(_didTriggerLongPressGestureRecognizer), with: nil, afterDelay: longPressDelay)
	}

	func handleTouchMoved(at pointInSender: NSPoint, from view: NSView) {
		guard let initial = initialLocation else { return }
		let location = view.convert(pointInSender, to: self)
		if abs(location.x - initial.x) > 10 {
			cancelLongPress()
		}
	}

	func handleTouchEnded() {
		cancelLongPress()
	}

	func handleTouchCancelled() {
		cancelLongPress()
	}

	private func cancelLongPress() {
		NSObject.cancelPreviousPerformRequests(withTarget: self, selector: #selector(_didTriggerLongPressGestureRecognizer), object: nil)
	}

	@objc private func _didTriggerLongPressGestureRecognizer() {
		guard didCallLongPressHandler == false, let location = initialLocation else { return }
		didCallLongPressHandler = true
		os_log("[Dock][Scrubber] Long press triggered at: %{public}@", log: dockLongPressLog, type: .default, NSStringFromPoint(location))
		didLongPressAtLocation?(location)
	}

	// MARK: NSPressGestureRecognizer fallback

	@objc private func handlePressGesture(_ gesture: NSPressGestureRecognizer) {
		guard gesture.state == .began, didCallLongPressHandler == false else { return }
		didCallLongPressHandler = true
		let location = gesture.location(in: self)
		os_log("[Dock][Scrubber] Long press triggered (press gesture) at: %{public}@", log: dockLongPressLog, type: .default, NSStringFromPoint(location))
		didLongPressAtLocation?(location)
	}

	// MARK: Direct touch overrides (fallback, if touches hit the scrubber itself)

	override func touchesBegan(with event: NSEvent) {
		super.touchesBegan(with: event)
		guard let touch = event.allTouches().first else { return }
		handleTouchBegan(at: touch.location(in: self), from: self)
	}

	override func touchesMoved(with event: NSEvent) {
		super.touchesMoved(with: event)
		guard let touch = event.allTouches().first else { return }
		handleTouchMoved(at: touch.location(in: self), from: self)
	}

	override func touchesEnded(with event: NSEvent) {
		handleTouchEnded()
		super.touchesEnded(with: event)
	}

	override func touchesCancelled(with event: NSEvent) {
		handleTouchCancelled()
		super.touchesCancelled(with: event)
	}

	/// Resets the long-press flag, so a normal selection is not suppressed anymore.
	func resetLongPressFlag() {
		didCallLongPressHandler = false
	}

}
