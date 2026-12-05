//
//  ExcludedApps.swift
//  Dock
//
//  Configurable blacklist of apps hidden from the widget.
//  Read from defaults domain "com.pigigaldi.pock.Dock" (key: `excludedBundleIdentifiers`),
//  falling back to Pock's own domain, then to the built-in default (Google Chrome).
//
//  Example (Terminal):
//    defaults write com.pigigaldi.pock.Dock excludedBundleIdentifiers -array com.google.Chrome
//

import Foundation

enum ExcludedApps {

	/// Dedicated defaults domain for widget-specific settings.
	static let suiteName = "com.pigigaldi.pock.Dock"
	/// Defaults key holding the blacklist.
	static let defaultsKey = "excludedBundleIdentifiers"
	/// Used when no value is set in any domain.
	private static let defaultExcludedApps = ["com.google.Chrome"]

	/// Suite defaults, also used to observe external changes (`defaults write`).
	static let suiteDefaults = UserDefaults(suiteName: suiteName) ?? .standard

	/// Path of the suite's plist file, watched for external changes.
	static var suiteDefaultsPlistPath: String {
		return NSHomeDirectory().appending("/Library/Preferences/\(suiteName).plist")
	}

	/// Current blacklist, as a set of lowercased bundle identifiers.
	static var bundleIdentifiers: Set<String> {
		/// Dedicated domain first...
		if let list = suiteDefaults.stringArray(forKey: defaultsKey) {
			return Set(list.map({ $0.lowercased() }))
		}
		/// ...then Pock's own domain...
		if let list = UserDefaults.standard.stringArray(forKey: defaultsKey) {
			return Set(list.map({ $0.lowercased() }))
		}
		/// ...then the built-in default.
		return Set(defaultExcludedApps.map({ $0.lowercased() }))
	}

	/// Whether an app with this bundle identifier should be hidden from the widget.
	static func isExcluded(_ bundleIdentifier: String?) -> Bool {
		guard let bundleIdentifier = bundleIdentifier, bundleIdentifier.isEmpty == false else {
			return false
		}
		return bundleIdentifiers.contains(bundleIdentifier.lowercased())
	}

}
