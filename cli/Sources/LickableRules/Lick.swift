import Foundation
import LickableCore

public enum LickID: String, Sendable, Equatable, Hashable, Codable, CaseIterable {
    case coreIOS = "core-ios"
    case liquidGlass = "liquid-glass"
    case iphoneDuo = "iphone-duo"
    case accessibility = "accessibility"
    case restraint = "restraint"
    case assetContrast = "asset-contrast"
    case macos = "macos"
    case watchos = "watchos"
    case visionos = "visionos"
}

public struct AssetRuleSummary: Sendable, Equatable, Codable {
    public let id: String
    public let name: String
    public let severity: RuleSeverity
    public let category: RuleCategory

    public init(id: String, name: String, severity: RuleSeverity, category: RuleCategory = .assetCatalog) {
        self.id = id
        self.name = name
        self.severity = severity
        self.category = category
    }
}

public struct Lick: Sendable {
    public let id: LickID
    public let name: String
    public let description: String
    public let autoActivationDescription: String
    public let rules: [any LickableRule]
    public let assetRules: [AssetRuleSummary]

    public var totalRuleCount: Int { rules.count + assetRules.count }

    public init(
        id: LickID,
        name: String,
        description: String,
        autoActivationDescription: String,
        rules: [any LickableRule],
        assetRules: [AssetRuleSummary] = []
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.autoActivationDescription = autoActivationDescription
        self.rules = rules
        self.assetRules = assetRules
    }

    public func isAutoEnabled(for project: ProjectContext) -> Bool {
        switch id {
        case .coreIOS, .accessibility, .restraint, .assetContrast:
            return true
        case .liquidGlass:
            return project.liquidGlassEnabled
        case .iphoneDuo:
            return project.targetsIPhoneDuo
        case .macos:
            return project.platforms.contains(.macos)
        case .watchos:
            return project.platforms.contains(.watchos)
        case .visionos:
            return project.platforms.contains(.visionos)
        }
    }
}

public struct LickRegistry: Sendable {
    public let licks: [Lick]

    public init(licks: [Lick]) {
        self.licks = licks
    }

    public static let `default` = LickRegistry(licks: [
        Lick(
            id: .coreIOS,
            name: "Core iOS Craft",
            description: "Foundational Apple HIG surfaces, native controls, sheets, microcopy, typography, adaptivity, and SwiftUI identity/performance rules (iOS 17/18+).",
            autoActivationDescription: "Always enabled on iOS 17/18+",
            rules: [
                ScrollContentBackgroundHiddenRule(),
                FloatingKeyboardToolbarRule(),
                LegacyDeviceBranchingRule(),
                FixedFontSizeRule(),
                UndersizedCaption2Rule(),
                PlainButtonStyleRule(),
                SheetBottomSaveBarRule(),
                LegacyUIKitHapticsRule(),
                EnumeratedForEachRule(),
                HardcodedViewColorRule(),
                HardcodedBezelOffsetRule(),
                CustomSegmentedControlRule(),
                GeometryReaderMisuseRule(),
                ScrollViewCardStackRule(),
                ManualListDividerRule(),
                CustomSignInWithAppleRule(),
                MissingDismissGuardRule(),
                DestructiveActionRoleRule(),
                SheetFormWithoutNavStackRule(),
                SearchableMissingEmptyStateRule(),
                FixedColumnGridRule(),
                SizeClassStackSwapRule(),
                CenteredMediaRowRule(),
                MissingMonospacedDigitRule(),
                UnscaledCustomFontRule(),
                VagueDialogCopyRule(),
                VerboseTabLabelRule(),
                UppercaseTextCaseRule(),
                ImplicitBareAnimationRule(),
                AnyViewInCollectionRule(),
                UnstableSelfForEachRule(),
                InlineForEachSortFilterRule(),
                LegacyNavigationViewRule(),
                LegacyOnChangeRule(),
                InlineObservedObjectRule(),
                SideEffectInBodyRule(),
            ]
        ),
        Lick(
            id: .liquidGlass,
            name: "Liquid Glass (iOS 26+)",
            description: "iOS 26/27 Liquid Glass layer separation, GlassEffectContainer grouping, bare SF Symbols, tint restraint, and @Animatable adoption.",
            autoActivationDescription: "Auto-enabled when min_ios_version >= 26.0",
            rules: [
                PreEnclosedGlassSymbolRule(),
                LegacyAnimatablePairRule(),
                GlassOnContentRule(),
                StackedGlassMaterialRule(),
                MissingGlassContainerRule(),
                OverTintedGlassRule(),
            ]
        ),
        Lick(
            id: .iphoneDuo,
            name: "iPhone Duo Continuity",
            description: "Opt-in posture continuity, readable line lengths, and adaptive splits for foldable iPhone Duo targets.",
            autoActivationDescription: "Opt-in via PRODUCT.md (targets_iphone_duo: true)",
            rules: [
                DuoUnconstrainedProseRule(),
                DuoRigidSplitRule(),
            ]
        ),
        Lick(
            id: .accessibility,
            name: "Accessibility & VoiceOver",
            description: "VoiceOver labels, >=44pt touch targets, Reduce Motion parity, tap-gesture accessibility, card grouping, line limits, and zero-jump AsyncImage.",
            autoActivationDescription: "Always enabled",
            rules: [
                UnlabelledIconButtonRule(),
                Sub44ptHitTargetRule(),
                MissingReduceMotionFallbackRule(),
                UnframedAsyncImageRule(),
                RedundantAccessibilityNounRule(),
                TapGestureInsteadOfButtonRule(),
                UncombinedComplexRowRule(),
                RigidSingleLineLimitRule(),
            ]
        ),
        Lick(
            id: .restraint,
            name: "Cupertino Restraint",
            description: "Penalizes invented chrome: inline dismissible tip footers and persistent Offline toolbar badges on offline-first apps.",
            autoActivationDescription: "Always enabled (LK-R02 activates on offline_posture: offline-first)",
            rules: [
                InlineTipFooterRule(),
                OfflineBadgeRestraintRule(),
            ]
        ),
        Lick(
            id: .assetContrast,
            name: "Asset Catalog WCAG Contrast",
            description: "Audits Assets.xcassets color sets for WCAG 2.1 AA contrast across Light, Dark, Elevated Dark, and High Contrast appearances.",
            autoActivationDescription: "Always enabled when *.colorset bundles exist",
            rules: [],
            assetRules: [
                AssetRuleSummary(id: "LK-C01", name: "Asset Catalog color fails WCAG AA contrast", severity: .warn),
                AssetRuleSummary(id: "LK-C02", name: "Color set missing Dark Mode appearance variant", severity: .warn),
            ]
        ),
        Lick(
            id: .macos,
            name: "macOS Desktop Overlay",
            description: "Native Settings scenes, menu bar Commands, and guarding iOS-only modifiers on macOS targets.",
            autoActivationDescription: "Auto-enabled when project targets macOS",
            rules: [
                MacOSMissingSettingsSceneRule(),
                MacOSIOSOnlyModifierRule(),
                MacOSMissingMenuCommandsRule(),
            ]
        ),
        Lick(
            id: .watchos,
            name: "watchOS Wrist Overlay",
            description: "OLED black-ground discipline, narrow-screen single-column layout, and wrist-raise legibility on watchOS.",
            autoActivationDescription: "Auto-enabled when project targets watchOS",
            rules: [
                WatchOSBrightBackgroundRule(),
                WatchOSDenseHorizontalStackRule(),
                WatchOSTinyFontRule(),
            ]
        ),
        Lick(
            id: .visionos,
            name: "visionOS Spatial Overlay",
            description: "Eye-tracking .hoverEffect(), glassmorphic window preservation, and spatial .ornament placement on visionOS.",
            autoActivationDescription: "Auto-enabled when project targets visionOS",
            rules: [
                VisionOSMissingHoverEffectRule(),
                VisionOSOpaqueWindowBackgroundRule(),
                VisionOSMissingOrnamentForBottomBarRule(),
            ]
        ),
    ])

    public var allRules: [any LickableRule] {
        licks.flatMap { $0.rules }
    }

    public var totalRuleCount: Int {
        licks.reduce(0) { $0 + $1.totalRuleCount }
    }

    public func activeLicks(for project: ProjectContext, overrideLicks: [String]? = nil) -> [Lick] {
        if let explicit = overrideLicks, !explicit.isEmpty {
            let wanted = Set(explicit.map { $0.lowercased() })
            return licks.filter { wanted.contains($0.id.rawValue) }
        }

        let disabled = Set(project.config.disabledLicks.map { $0.lowercased() })
        if let configEnabled = project.config.enabledLicks, !configEnabled.isEmpty {
            let wanted = Set(configEnabled.map { $0.lowercased() })
            return licks.filter { wanted.contains($0.id.rawValue) && !disabled.contains($0.id.rawValue) }
        }

        return licks.filter { $0.isAutoEnabled(for: project) && !disabled.contains($0.id.rawValue) }
    }
}
