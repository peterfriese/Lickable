import Foundation
import LickableCore

public enum LickID: String, Sendable, Equatable, Hashable, Codable, CaseIterable {
    case coreIOS = "core-ios"
    case liquidGlass = "liquid-glass"
    case iphoneDuo = "iphone-duo"
    case accessibility = "accessibility"
    case restraint = "restraint"
}

public struct Lick: Sendable {
    public let id: LickID
    public let name: String
    public let description: String
    public let autoActivationDescription: String
    public let rules: [any LickableRule]

    public init(
        id: LickID,
        name: String,
        description: String,
        autoActivationDescription: String,
        rules: [any LickableRule]
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.autoActivationDescription = autoActivationDescription
        self.rules = rules
    }

    public func isAutoEnabled(for project: ProjectContext) -> Bool {
        switch id {
        case .coreIOS, .accessibility, .restraint:
            return true
        case .liquidGlass:
            return project.liquidGlassEnabled
        case .iphoneDuo:
            return project.targetsIPhoneDuo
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
            description: "Foundational Apple HIG surfaces, native controls, sheets, typography, adaptivity, and SwiftUI identity rules (iOS 17/18+).",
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
                FixedColumnGridRule(),
                SizeClassStackSwapRule(),
                CenteredMediaRowRule(),
                MissingMonospacedDigitRule(),
                ImplicitBareAnimationRule(),
                AnyViewInCollectionRule(),
                UnstableSelfForEachRule(),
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
            description: "VoiceOver labels on icon buttons, >=44pt touch targets, Reduce Motion parity, and zero-jump AsyncImage placeholders.",
            autoActivationDescription: "Always enabled",
            rules: [
                UnlabelledIconButtonRule(),
                Sub44ptHitTargetRule(),
                MissingReduceMotionFallbackRule(),
                UnframedAsyncImageRule(),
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
    ])

    public var allRules: [any LickableRule] {
        licks.flatMap { $0.rules }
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
