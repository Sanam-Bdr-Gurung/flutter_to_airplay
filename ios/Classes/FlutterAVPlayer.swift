//
//  FlutterAVPlayer.swift
//  flutter_to_airplay
//
//  Created by Junaid Rehmat on 22/08/2020.
//

import Foundation
import UIKit
import AVKit
import MediaPlayer
import Flutter

final class FlutterAVPlayer: NSObject, FlutterPlatformView {
    private let playerVC = AVPlayerViewController()

    init(frame: CGRect,
         viewIdentifier: CLongLong,
         arguments: Dictionary<String, Any>,
         binaryMessenger: FlutterBinaryMessenger)
    {
        super.init()

        // Configure the player from either a remote URL or a local asset/file
        if let urlString = arguments["url"] as? String,
           let url = URL(string: urlString) {
            playerVC.player = AVPlayer(url: url)
        } else if let filePath = arguments["file"] as? String {
            // Try to resolve Flutter asset -> actual path first
            if let flutterVC = Self.getFlutterViewController() {
                let lookUpKey = flutterVC.lookupKey(forAsset: filePath)
                if let resolvedPath = Bundle.main.path(forResource: lookUpKey, ofType: nil) {
                    playerVC.player = AVPlayer(url: URL(fileURLWithPath: resolvedPath))
                } else {
                    // Fallback: treat filePath as an absolute/relative file URL (Issue#29 behavior)
                    playerVC.player = AVPlayer(url: URL(fileURLWithPath: filePath))
                }
            } else {
                // If we can't locate the FlutterViewController, still try the raw path
                playerVC.player = AVPlayer(url: URL(fileURLWithPath: filePath))
            }
        }

        // Only start if a player exists
        playerVC.player?.play()
    }

    func view() -> UIView {
        return playerVC.view
    }
}

// MARK: - Helpers
private extension FlutterAVPlayer {
    /// Finds the app's current FlutterViewController in a safe, iOS 13+ friendly way.
    static func getFlutterViewController() -> FlutterViewController? {
        // 1) Prefer the key window from connected scenes
        if let root = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .flatMap({ $0.windows })
            .first(where: { $0.isKeyWindow })?
            .rootViewController
        {
            if let flutter = root as? FlutterViewController { return flutter }
            if let flutter = root.presentedViewController as? FlutterViewController { return flutter }
        }

        // 2) Fallback to AppDelegate.window (can be nil or double-optional on newer SDKs)
        if let appDelegate = UIApplication.shared.delegate as? FlutterAppDelegate,
           let root = appDelegate.window??.rootViewController {
            return (root as? FlutterViewController) ?? (root.presentedViewController as? FlutterViewController)
        }

        return nil
    }
}
