import Charts
import EngineVM
import Foundation
import SwiftUI

@MainActor
func value_AccessibilityChildBehavior(_ id: Int, _ tokens: RenderContext) -> AccessibilityChildBehavior {
    switch id {
    case 1: return AccessibilityChildBehavior.contain
    case 2: return AccessibilityChildBehavior.ignore
    default: return AccessibilityChildBehavior.combine
    }
}

@MainActor
func value_AccessibilityHeadingLevel(_ id: Int, _ tokens: RenderContext) -> AccessibilityHeadingLevel {
    switch id {
    case 1: return AccessibilityHeadingLevel.h2
    case 2: return AccessibilityHeadingLevel.h3
    case 3: return AccessibilityHeadingLevel.h4
    case 4: return AccessibilityHeadingLevel.h5
    case 5: return AccessibilityHeadingLevel.h6
    case 6: return AccessibilityHeadingLevel.unspecified
    default: return AccessibilityHeadingLevel.h1
    }
}

@MainActor
func value_AccessibilityTextContentType(_ id: Int, _ tokens: RenderContext) -> AccessibilityTextContentType {
    switch id {
    case 1: return AccessibilityTextContentType.fileSystem
    case 2: return AccessibilityTextContentType.messaging
    case 3: return AccessibilityTextContentType.narrative
    case 4: return AccessibilityTextContentType.plain
    case 5: return AccessibilityTextContentType.sourceCode
    case 6: return AccessibilityTextContentType.spreadsheet
    case 7: return AccessibilityTextContentType.wordProcessing
    default: return AccessibilityTextContentType.console
    }
}

@MainActor
func value_Alignment(_ id: Int, _ tokens: RenderContext) -> Alignment {
    switch id {
    case 1: return Alignment.bottomLeading
    case 2: return Alignment.bottomTrailing
    case 3: return Alignment.center
    case 4: return Alignment.centerFirstTextBaseline
    case 5: return Alignment.centerLastTextBaseline
    case 6: return Alignment.leading
    case 7: return Alignment.leadingFirstTextBaseline
    case 8: return Alignment.leadingLastTextBaseline
    case 9: return Alignment.top
    case 10: return Alignment.topLeading
    case 11: return Alignment.topTrailing
    case 12: return Alignment.trailing
    case 13: return Alignment.trailingFirstTextBaseline
    case 14: return Alignment.trailingLastTextBaseline
    default: return Alignment.bottom
    }
}

@MainActor
func value_AlternatingRowBackgroundBehavior(_ id: Int, _ tokens: RenderContext) -> AlternatingRowBackgroundBehavior {
    switch id {
    case 1: return AlternatingRowBackgroundBehavior.disabled
    case 2: return AlternatingRowBackgroundBehavior.enabled
    default: return AlternatingRowBackgroundBehavior.automatic
    }
}

@MainActor
func value_Angle(_ id: Int, _ tokens: RenderContext) -> Angle {
    switch id {
    default: return Angle.zero
    }
}

@MainActor
func value_Animation(_ id: Int, _ tokens: RenderContext) -> Animation {
    switch id {
    case 1: return Animation.bouncy
    case 2: return Animation.easeIn
    case 3: return Animation.easeInOut
    case 4: return Animation.easeOut
    case 5: return Animation.interactiveSpring
    case 6: return Animation.interpolatingSpring
    case 7: return Animation.linear
    case 8: return Animation.smooth
    case 9: return Animation.snappy
    case 10: return Animation.spring
    default: return Animation.`default`
    }
}

@MainActor
func value_AnnotationOverflowResolution(_ id: Int, _ tokens: RenderContext) -> AnnotationOverflowResolution {
    switch id {
    default: return AnnotationOverflowResolution.automatic
    }
}

@MainActor
func value_AnnotationPosition(_ id: Int, _ tokens: RenderContext) -> AnnotationPosition {
    switch id {
    case 1: return AnnotationPosition.bottom
    case 2: return AnnotationPosition.bottomLeading
    case 3: return AnnotationPosition.bottomTrailing
    case 4: return AnnotationPosition.leading
    case 5: return AnnotationPosition.overlay
    case 6: return AnnotationPosition.top
    case 7: return AnnotationPosition.topLeading
    case 8: return AnnotationPosition.topTrailing
    case 9: return AnnotationPosition.trailing
    default: return AnnotationPosition.automatic
    }
}

@MainActor
func value_AnyShapeStyleValue(_ id: Int, _ tokens: RenderContext) -> AnyShapeStyle {
    switch id {
    case 1: return AnyShapeStyle(tokens.color("black") ?? Color.black)
    case 2: return AnyShapeStyle(tokens.color("blue") ?? Color.blue)
    case 3: return AnyShapeStyle(tokens.color("brown") ?? Color.brown)
    case 4: return AnyShapeStyle(tokens.color("clear") ?? Color.clear)
    case 5: return AnyShapeStyle(tokens.color("cyan") ?? Color.cyan)
    case 6: return AnyShapeStyle(tokens.color("gray") ?? Color.gray)
    case 7: return AnyShapeStyle(tokens.color("green") ?? Color.green)
    case 8: return AnyShapeStyle(tokens.color("indigo") ?? Color.indigo)
    case 9: return AnyShapeStyle(tokens.color("mint") ?? Color.mint)
    case 10: return AnyShapeStyle(tokens.color("orange") ?? Color.orange)
    case 11: return AnyShapeStyle(tokens.color("pink") ?? Color.pink)
    case 12: return AnyShapeStyle(tokens.color("primary") ?? Color.primary)
    case 13: return AnyShapeStyle(tokens.color("purple") ?? Color.purple)
    case 14: return AnyShapeStyle(tokens.color("red") ?? Color.red)
    case 15: return AnyShapeStyle(tokens.color("secondary") ?? Color.secondary)
    case 16: return AnyShapeStyle(tokens.color("teal") ?? Color.teal)
    case 17: return AnyShapeStyle(tokens.color("white") ?? Color.white)
    case 18: return AnyShapeStyle(tokens.color("yellow") ?? Color.yellow)
    case 19: return AnyShapeStyle(BackgroundStyle.background)
    case 20: return AnyShapeStyle(Material.bar)
    case 21: return AnyShapeStyle(tokens.color("black") ?? Color.black)
    case 22: return AnyShapeStyle(tokens.color("blue") ?? Color.blue)
    case 23: return AnyShapeStyle(tokens.color("brown") ?? Color.brown)
    case 24: return AnyShapeStyle(tokens.color("clear") ?? Color.clear)
    case 25: return AnyShapeStyle(tokens.color("cyan") ?? Color.cyan)
    case 26: return AnyShapeStyle(FillShapeStyle.fill)
    case 27: return AnyShapeStyle(ForegroundStyle.foreground)
    case 28: return AnyShapeStyle(tokens.color("gray") ?? Color.gray)
    case 29: return AnyShapeStyle(tokens.color("green") ?? Color.green)
    case 30: return AnyShapeStyle(tokens.color("indigo") ?? Color.indigo)
    case 31: return AnyShapeStyle(LinkShapeStyle.link)
    case 32: return AnyShapeStyle(tokens.color("mint") ?? Color.mint)
    case 33: return AnyShapeStyle(tokens.color("orange") ?? Color.orange)
    case 34: return AnyShapeStyle(tokens.color("pink") ?? Color.pink)
    case 35: return AnyShapeStyle(PlaceholderTextShapeStyle.placeholder)
    case 36: return AnyShapeStyle(HierarchicalShapeStyle.primary)
    case 37: return AnyShapeStyle(tokens.color("purple") ?? Color.purple)
    case 38: return AnyShapeStyle(HierarchicalShapeStyle.quaternary)
    case 39: return AnyShapeStyle(HierarchicalShapeStyle.quinary)
    case 40: return AnyShapeStyle(tokens.color("red") ?? Color.red)
    case 41: return AnyShapeStyle(Material.regularMaterial)
    case 42: return AnyShapeStyle(HierarchicalShapeStyle.secondary)
    case 43: return AnyShapeStyle(SelectionShapeStyle.selection)
    case 44: return AnyShapeStyle(SeparatorShapeStyle.separator)
    case 45: return AnyShapeStyle(tokens.color("teal") ?? Color.teal)
    case 46: return AnyShapeStyle(HierarchicalShapeStyle.tertiary)
    case 47: return AnyShapeStyle(Material.thickMaterial)
    case 48: return AnyShapeStyle(Material.thinMaterial)
    case 49: return AnyShapeStyle(TintShapeStyle.tint)
    case 50: return AnyShapeStyle(Material.ultraThickMaterial)
    case 51: return AnyShapeStyle(Material.ultraThinMaterial)
    case 52: return AnyShapeStyle(tokens.color("white") ?? Color.white)
    case 53: return AnyShapeStyle(WindowBackgroundShapeStyle.windowBackground)
    case 54: return AnyShapeStyle(tokens.color("yellow") ?? Color.yellow)
    default: return AnyShapeStyle(tokens.color("accentColor") ?? Color.accentColor)
    }
}

@MainActor
func value_AnyTransition(_ id: Int, _ tokens: RenderContext) -> AnyTransition {
    switch id {
    case 1: return AnyTransition.opacity
    case 2: return AnyTransition.scale
    case 3: return AnyTransition.slide
    default: return AnyTransition.identity
    }
}

@MainActor
func value_Axis(_ id: Int, _ tokens: RenderContext) -> Axis {
    switch id {
    case 1: return Axis.vertical
    default: return Axis.horizontal
    }
}

@MainActor
func value_Axis_Set(_ id: Int, _ tokens: RenderContext) -> Axis.Set {
    switch id {
    case 1: return Axis.Set.vertical
    default: return Axis.Set.horizontal
    }
}

@MainActor
func value_BadgeProminence(_ id: Int, _ tokens: RenderContext) -> BadgeProminence {
    switch id {
    case 1: return BadgeProminence.increased
    case 2: return BadgeProminence.standard
    default: return BadgeProminence.decreased
    }
}

@MainActor
func value_BlendMode(_ id: Int, _ tokens: RenderContext) -> BlendMode {
    switch id {
    case 1: return BlendMode.colorBurn
    case 2: return BlendMode.colorDodge
    case 3: return BlendMode.darken
    case 4: return BlendMode.destinationOut
    case 5: return BlendMode.destinationOver
    case 6: return BlendMode.difference
    case 7: return BlendMode.exclusion
    case 8: return BlendMode.hardLight
    case 9: return BlendMode.hue
    case 10: return BlendMode.lighten
    case 11: return BlendMode.luminosity
    case 12: return BlendMode.multiply
    case 13: return BlendMode.normal
    case 14: return BlendMode.overlay
    case 15: return BlendMode.plusDarker
    case 16: return BlendMode.plusLighter
    case 17: return BlendMode.saturation
    case 18: return BlendMode.screen
    case 19: return BlendMode.softLight
    case 20: return BlendMode.sourceAtop
    default: return BlendMode.color
    }
}

@MainActor
func value_ButtonBorderShape(_ id: Int, _ tokens: RenderContext) -> ButtonBorderShape {
    switch id {
    case 1: return ButtonBorderShape.capsule
    case 2: return ButtonBorderShape.circle
    case 3: return ButtonBorderShape.roundedRectangle
    default: return ButtonBorderShape.automatic
    }
}

@MainActor
func value_ButtonRepeatBehavior(_ id: Int, _ tokens: RenderContext) -> ButtonRepeatBehavior {
    switch id {
    case 1: return ButtonRepeatBehavior.disabled
    case 2: return ButtonRepeatBehavior.enabled
    default: return ButtonRepeatBehavior.automatic
    }
}

@MainActor
func value_ButtonRole(_ id: Int, _ tokens: RenderContext) -> ButtonRole {
    switch id {
    case 1: return ButtonRole.destructive
    default: return ButtonRole.cancel
    }
}

@MainActor
func value_Color(_ id: Int, _ tokens: RenderContext) -> Color {
    switch id {
    case 1: return tokens.color("black") ?? Color.black
    case 2: return tokens.color("blue") ?? Color.blue
    case 3: return tokens.color("brown") ?? Color.brown
    case 4: return tokens.color("clear") ?? Color.clear
    case 5: return tokens.color("cyan") ?? Color.cyan
    case 6: return tokens.color("gray") ?? Color.gray
    case 7: return tokens.color("green") ?? Color.green
    case 8: return tokens.color("indigo") ?? Color.indigo
    case 9: return tokens.color("mint") ?? Color.mint
    case 10: return tokens.color("orange") ?? Color.orange
    case 11: return tokens.color("pink") ?? Color.pink
    case 12: return tokens.color("primary") ?? Color.primary
    case 13: return tokens.color("purple") ?? Color.purple
    case 14: return tokens.color("red") ?? Color.red
    case 15: return tokens.color("secondary") ?? Color.secondary
    case 16: return tokens.color("teal") ?? Color.teal
    case 17: return tokens.color("white") ?? Color.white
    case 18: return tokens.color("yellow") ?? Color.yellow
    default: return tokens.color("accentColor") ?? Color.accentColor
    }
}

@MainActor
func value_Color_RGBColorSpace(_ id: Int, _ tokens: RenderContext) -> Color.RGBColorSpace {
    switch id {
    case 1: return Color.RGBColorSpace.sRGB
    case 2: return Color.RGBColorSpace.sRGBLinear
    default: return Color.RGBColorSpace.displayP3
    }
}

@MainActor
func value_ColorRenderingMode(_ id: Int, _ tokens: RenderContext) -> ColorRenderingMode {
    switch id {
    case 1: return ColorRenderingMode.linear
    case 2: return ColorRenderingMode.nonLinear
    default: return ColorRenderingMode.extendedLinear
    }
}

@MainActor
func value_ColorScheme(_ id: Int, _ tokens: RenderContext) -> ColorScheme {
    switch id {
    case 1: return ColorScheme.light
    default: return ColorScheme.dark
    }
}

@MainActor
func value_ColorStyleValue(_ id: Int, _ tokens: RenderContext) -> AnyShapeStyle {
    switch id {
    case 1: return AnyShapeStyle(tokens.color("black") ?? Color.black)
    case 2: return AnyShapeStyle(tokens.color("blue") ?? Color.blue)
    case 3: return AnyShapeStyle(tokens.color("brown") ?? Color.brown)
    case 4: return AnyShapeStyle(tokens.color("clear") ?? Color.clear)
    case 5: return AnyShapeStyle(tokens.color("cyan") ?? Color.cyan)
    case 6: return AnyShapeStyle(tokens.color("gray") ?? Color.gray)
    case 7: return AnyShapeStyle(tokens.color("green") ?? Color.green)
    case 8: return AnyShapeStyle(tokens.color("indigo") ?? Color.indigo)
    case 9: return AnyShapeStyle(tokens.color("mint") ?? Color.mint)
    case 10: return AnyShapeStyle(tokens.color("orange") ?? Color.orange)
    case 11: return AnyShapeStyle(tokens.color("pink") ?? Color.pink)
    case 12: return AnyShapeStyle(tokens.color("primary") ?? Color.primary)
    case 13: return AnyShapeStyle(tokens.color("purple") ?? Color.purple)
    case 14: return AnyShapeStyle(tokens.color("red") ?? Color.red)
    case 15: return AnyShapeStyle(tokens.color("secondary") ?? Color.secondary)
    case 16: return AnyShapeStyle(tokens.color("teal") ?? Color.teal)
    case 17: return AnyShapeStyle(tokens.color("white") ?? Color.white)
    case 18: return AnyShapeStyle(tokens.color("yellow") ?? Color.yellow)
    default: return AnyShapeStyle(tokens.color("accentColor") ?? Color.accentColor)
    }
}

@MainActor
func value_ContentMarginPlacement(_ id: Int, _ tokens: RenderContext) -> ContentMarginPlacement {
    switch id {
    case 1: return ContentMarginPlacement.scrollContent
    case 2: return ContentMarginPlacement.scrollIndicators
    default: return ContentMarginPlacement.automatic
    }
}

@MainActor
func value_ContentMode(_ id: Int, _ tokens: RenderContext) -> ContentMode {
    switch id {
    case 1: return ContentMode.fit
    default: return ContentMode.fill
    }
}

@MainActor
func value_ContentShapeKinds(_ id: Int, _ tokens: RenderContext) -> ContentShapeKinds {
    switch id {
    case 1: return ContentShapeKinds.dragPreview
    case 2: return ContentShapeKinds.focusEffect
    case 3: return ContentShapeKinds.interaction
    default: return ContentShapeKinds.accessibility
    }
}

@MainActor
func value_ContentTransition(_ id: Int, _ tokens: RenderContext) -> ContentTransition {
    switch id {
    case 1: return ContentTransition.interpolate
    case 2: return ContentTransition.opacity
    case 3: return ContentTransition.symbolEffect
    default: return ContentTransition.identity
    }
}

@MainActor
func value_ControlSize(_ id: Int, _ tokens: RenderContext) -> ControlSize {
    switch id {
    case 1: return ControlSize.large
    case 2: return ControlSize.mini
    case 3: return ControlSize.regular
    case 4: return ControlSize.small
    default: return ControlSize.extraLarge
    }
}

@MainActor
func value_DialogSeverity(_ id: Int, _ tokens: RenderContext) -> DialogSeverity {
    switch id {
    case 1: return DialogSeverity.critical
    case 2: return DialogSeverity.standard
    default: return DialogSeverity.automatic
    }
}

@MainActor
func value_DynamicTypeSize(_ id: Int, _ tokens: RenderContext) -> DynamicTypeSize {
    switch id {
    case 1: return DynamicTypeSize.accessibility2
    case 2: return DynamicTypeSize.accessibility3
    case 3: return DynamicTypeSize.accessibility4
    case 4: return DynamicTypeSize.accessibility5
    case 5: return DynamicTypeSize.large
    case 6: return DynamicTypeSize.medium
    case 7: return DynamicTypeSize.small
    case 8: return DynamicTypeSize.xLarge
    case 9: return DynamicTypeSize.xSmall
    case 10: return DynamicTypeSize.xxLarge
    case 11: return DynamicTypeSize.xxxLarge
    default: return DynamicTypeSize.accessibility1
    }
}

@MainActor
func value_Edge_Set(_ id: Int, _ tokens: RenderContext) -> Edge.Set {
    switch id {
    case 1: return Edge.Set.bottom
    case 2: return Edge.Set.horizontal
    case 3: return Edge.Set.leading
    case 4: return Edge.Set.top
    case 5: return Edge.Set.trailing
    case 6: return Edge.Set.vertical
    default: return Edge.Set.all
    }
}

@MainActor
func value_FileDialogBrowserOptions(_ id: Int, _ tokens: RenderContext) -> FileDialogBrowserOptions {
    switch id {
    case 1: return FileDialogBrowserOptions.enumeratePackages
    case 2: return FileDialogBrowserOptions.includeHiddenFiles
    default: return FileDialogBrowserOptions.displayFileExtensions
    }
}

@MainActor
func value_FocusInteractions(_ id: Int, _ tokens: RenderContext) -> FocusInteractions {
    switch id {
    case 1: return FocusInteractions.automatic
    case 2: return FocusInteractions.edit
    default: return FocusInteractions.activate
    }
}

@MainActor
func value_Font(_ id: Int, _ tokens: RenderContext) -> Font {
    switch id {
    case 1: return tokens.font("callout") ?? Font.callout
    case 2: return tokens.font("caption") ?? Font.caption
    case 3: return tokens.font("caption2") ?? Font.caption2
    case 4: return tokens.font("footnote") ?? Font.footnote
    case 5: return tokens.font("headline") ?? Font.headline
    case 6: return tokens.font("largeTitle") ?? Font.largeTitle
    case 7: return tokens.font("subheadline") ?? Font.subheadline
    case 8: return tokens.font("title") ?? Font.title
    case 9: return tokens.font("title2") ?? Font.title2
    case 10: return tokens.font("title3") ?? Font.title3
    default: return tokens.font("body") ?? Font.body
    }
}

@MainActor
func value_Font_Design(_ id: Int, _ tokens: RenderContext) -> Font.Design {
    switch id {
    case 1: return Font.Design.monospaced
    case 2: return Font.Design.rounded
    case 3: return Font.Design.serif
    default: return Font.Design.`default`
    }
}

@MainActor
func value_Font_Leading(_ id: Int, _ tokens: RenderContext) -> Font.Leading {
    switch id {
    case 1: return Font.Leading.standard
    case 2: return Font.Leading.tight
    default: return Font.Leading.loose
    }
}

@MainActor
func value_Font_TextStyle(_ id: Int, _ tokens: RenderContext) -> Font.TextStyle {
    switch id {
    case 1: return Font.TextStyle.callout
    case 2: return Font.TextStyle.caption
    case 3: return Font.TextStyle.caption2
    case 4: return Font.TextStyle.footnote
    case 5: return Font.TextStyle.headline
    case 6: return Font.TextStyle.largeTitle
    case 7: return Font.TextStyle.subheadline
    case 8: return Font.TextStyle.title
    case 9: return Font.TextStyle.title2
    case 10: return Font.TextStyle.title3
    default: return Font.TextStyle.body
    }
}

@MainActor
func value_Font_Weight(_ id: Int, _ tokens: RenderContext) -> Font.Weight {
    switch id {
    case 1: return Font.Weight.bold
    case 2: return Font.Weight.heavy
    case 3: return Font.Weight.light
    case 4: return Font.Weight.medium
    case 5: return Font.Weight.regular
    case 6: return Font.Weight.semibold
    case 7: return Font.Weight.thin
    case 8: return Font.Weight.ultraLight
    default: return Font.Weight.black
    }
}

@MainActor
func value_Font_Width(_ id: Int, _ tokens: RenderContext) -> Font.Width {
    switch id {
    case 1: return Font.Width.condensed
    case 2: return Font.Width.expanded
    case 3: return Font.Width.standard
    default: return Font.Width.compressed
    }
}

@MainActor
func value_HorizontalAlignment(_ id: Int, _ tokens: RenderContext) -> HorizontalAlignment {
    switch id {
    case 1: return HorizontalAlignment.leading
    case 2: return HorizontalAlignment.listRowSeparatorLeading
    case 3: return HorizontalAlignment.listRowSeparatorTrailing
    case 4: return HorizontalAlignment.trailing
    default: return HorizontalAlignment.center
    }
}

@MainActor
func value_HorizontalEdge(_ id: Int, _ tokens: RenderContext) -> HorizontalEdge {
    switch id {
    case 1: return HorizontalEdge.trailing
    default: return HorizontalEdge.leading
    }
}

@MainActor
func value_Image_DynamicRange(_ id: Int, _ tokens: RenderContext) -> Image.DynamicRange {
    switch id {
    case 1: return Image.DynamicRange.high
    case 2: return Image.DynamicRange.standard
    default: return Image.DynamicRange.constrainedHigh
    }
}

@MainActor
func value_Image_Scale(_ id: Int, _ tokens: RenderContext) -> Image.Scale {
    switch id {
    case 1: return Image.Scale.medium
    case 2: return Image.Scale.small
    default: return Image.Scale.large
    }
}

@MainActor
func value_InterpolationMethod(_ id: Int, _ tokens: RenderContext) -> InterpolationMethod {
    switch id {
    case 1: return InterpolationMethod.catmullRom
    case 2: return InterpolationMethod.linear
    case 3: return InterpolationMethod.monotone
    case 4: return InterpolationMethod.stepCenter
    case 5: return InterpolationMethod.stepEnd
    case 6: return InterpolationMethod.stepStart
    default: return InterpolationMethod.cardinal
    }
}

@MainActor
func value_LayoutDirectionBehavior(_ id: Int, _ tokens: RenderContext) -> LayoutDirectionBehavior {
    switch id {
    case 1: return LayoutDirectionBehavior.mirrors
    default: return LayoutDirectionBehavior.fixed
    }
}

@MainActor
func value_ListItemTint(_ id: Int, _ tokens: RenderContext) -> ListItemTint {
    switch id {
    default: return ListItemTint.monochrome
    }
}

@MainActor
func value_MarkDimension(_ id: Int, _ tokens: RenderContext) -> MarkDimension {
    switch id {
    default: return MarkDimension.automatic
    }
}

@MainActor
func value_MarkStackingMethod(_ id: Int, _ tokens: RenderContext) -> MarkStackingMethod {
    switch id {
    case 1: return MarkStackingMethod.normalized
    case 2: return MarkStackingMethod.standard
    case 3: return MarkStackingMethod.unstacked
    default: return MarkStackingMethod.center
    }
}

@MainActor
func value_MenuActionDismissBehavior(_ id: Int, _ tokens: RenderContext) -> MenuActionDismissBehavior {
    switch id {
    case 1: return MenuActionDismissBehavior.enabled
    default: return MenuActionDismissBehavior.automatic
    }
}

@MainActor
func value_MenuOrder(_ id: Int, _ tokens: RenderContext) -> MenuOrder {
    switch id {
    case 1: return MenuOrder.fixed
    default: return MenuOrder.automatic
    }
}

@MainActor
func value_PaletteSelectionEffect(_ id: Int, _ tokens: RenderContext) -> PaletteSelectionEffect {
    switch id {
    case 1: return PaletteSelectionEffect.custom
    default: return PaletteSelectionEffect.automatic
    }
}

@MainActor
func value_PinnedScrollableViews(_ id: Int, _ tokens: RenderContext) -> PinnedScrollableViews {
    switch id {
    case 1: return PinnedScrollableViews.sectionHeaders
    default: return PinnedScrollableViews.sectionFooters
    }
}

@MainActor
func value_Prominence(_ id: Int, _ tokens: RenderContext) -> Prominence {
    switch id {
    case 1: return Prominence.standard
    default: return Prominence.increased
    }
}

@MainActor
func value_RedactionReasons(_ id: Int, _ tokens: RenderContext) -> RedactionReasons {
    switch id {
    case 1: return RedactionReasons.placeholder
    case 2: return RedactionReasons.privacy
    default: return RedactionReasons.invalidated
    }
}

@MainActor
func value_RoundedCornerStyle(_ id: Int, _ tokens: RenderContext) -> RoundedCornerStyle {
    switch id {
    case 1: return RoundedCornerStyle.continuous
    default: return RoundedCornerStyle.circular
    }
}

@MainActor
func value_SafeAreaRegions(_ id: Int, _ tokens: RenderContext) -> SafeAreaRegions {
    switch id {
    case 1: return SafeAreaRegions.container
    case 2: return SafeAreaRegions.keyboard
    default: return SafeAreaRegions.all
    }
}

@MainActor
func value_ScenePadding(_ id: Int, _ tokens: RenderContext) -> ScenePadding {
    switch id {
    default: return ScenePadding.minimum
    }
}

@MainActor
func value_ScrollBounceBehavior(_ id: Int, _ tokens: RenderContext) -> ScrollBounceBehavior {
    switch id {
    case 1: return ScrollBounceBehavior.automatic
    case 2: return ScrollBounceBehavior.basedOnSize
    default: return ScrollBounceBehavior.always
    }
}

@MainActor
func value_ScrollDismissesKeyboardMode(_ id: Int, _ tokens: RenderContext) -> ScrollDismissesKeyboardMode {
    switch id {
    case 1: return ScrollDismissesKeyboardMode.immediately
    case 2: return ScrollDismissesKeyboardMode.interactively
    case 3: return ScrollDismissesKeyboardMode.never
    default: return ScrollDismissesKeyboardMode.automatic
    }
}

@MainActor
func value_ScrollIndicatorVisibility(_ id: Int, _ tokens: RenderContext) -> ScrollIndicatorVisibility {
    switch id {
    case 1: return ScrollIndicatorVisibility.hidden
    case 2: return ScrollIndicatorVisibility.never
    case 3: return ScrollIndicatorVisibility.visible
    default: return ScrollIndicatorVisibility.automatic
    }
}

@MainActor
func value_ShapeStyleColor(_ id: Int, _ tokens: RenderContext) -> Color {
    switch id {
    case 1: return tokens.color("blue") ?? Color.blue
    case 2: return tokens.color("brown") ?? Color.brown
    case 3: return tokens.color("clear") ?? Color.clear
    case 4: return tokens.color("cyan") ?? Color.cyan
    case 5: return tokens.color("gray") ?? Color.gray
    case 6: return tokens.color("green") ?? Color.green
    case 7: return tokens.color("indigo") ?? Color.indigo
    case 8: return tokens.color("mint") ?? Color.mint
    case 9: return tokens.color("orange") ?? Color.orange
    case 10: return tokens.color("pink") ?? Color.pink
    case 11: return tokens.color("purple") ?? Color.purple
    case 12: return tokens.color("red") ?? Color.red
    case 13: return tokens.color("teal") ?? Color.teal
    case 14: return tokens.color("white") ?? Color.white
    case 15: return tokens.color("yellow") ?? Color.yellow
    default: return tokens.color("black") ?? Color.black
    }
}

@MainActor
func value_SpringLoadingBehavior(_ id: Int, _ tokens: RenderContext) -> SpringLoadingBehavior {
    switch id {
    case 1: return SpringLoadingBehavior.disabled
    case 2: return SpringLoadingBehavior.enabled
    default: return SpringLoadingBehavior.automatic
    }
}

@MainActor
func value_SubmitLabel(_ id: Int, _ tokens: RenderContext) -> SubmitLabel {
    switch id {
    case 1: return SubmitLabel.`return`
    case 2: return SubmitLabel.done
    case 3: return SubmitLabel.go
    case 4: return SubmitLabel.join
    case 5: return SubmitLabel.next
    case 6: return SubmitLabel.route
    case 7: return SubmitLabel.search
    case 8: return SubmitLabel.send
    default: return SubmitLabel.`continue`
    }
}

@MainActor
func value_SymbolRenderingMode(_ id: Int, _ tokens: RenderContext) -> SymbolRenderingMode {
    switch id {
    case 1: return SymbolRenderingMode.monochrome
    case 2: return SymbolRenderingMode.multicolor
    case 3: return SymbolRenderingMode.palette
    default: return SymbolRenderingMode.hierarchical
    }
}

@MainActor
func value_SymbolVariants(_ id: Int, _ tokens: RenderContext) -> SymbolVariants {
    switch id {
    case 1: return SymbolVariants.fill
    case 2: return SymbolVariants.none
    case 3: return SymbolVariants.rectangle
    case 4: return SymbolVariants.slash
    case 5: return SymbolVariants.square
    default: return SymbolVariants.circle
    }
}

@MainActor
func value_Text_Case(_ id: Int, _ tokens: RenderContext) -> Text.Case {
    switch id {
    case 1: return Text.Case.uppercase
    default: return Text.Case.lowercase
    }
}

@MainActor
func value_Text_LineStyle_Pattern(_ id: Int, _ tokens: RenderContext) -> Text.LineStyle.Pattern {
    switch id {
    case 1: return Text.LineStyle.Pattern.dashDot
    case 2: return Text.LineStyle.Pattern.dashDotDot
    case 3: return Text.LineStyle.Pattern.dot
    case 4: return Text.LineStyle.Pattern.solid
    default: return Text.LineStyle.Pattern.dash
    }
}

@MainActor
func value_Text_Scale(_ id: Int, _ tokens: RenderContext) -> Text.Scale {
    switch id {
    case 1: return Text.Scale.secondary
    default: return Text.Scale.`default`
    }
}

@MainActor
func value_Text_TruncationMode(_ id: Int, _ tokens: RenderContext) -> Text.TruncationMode {
    switch id {
    case 1: return Text.TruncationMode.middle
    case 2: return Text.TruncationMode.tail
    default: return Text.TruncationMode.head
    }
}

@MainActor
func value_TextAlignment(_ id: Int, _ tokens: RenderContext) -> TextAlignment {
    switch id {
    case 1: return TextAlignment.leading
    case 2: return TextAlignment.trailing
    default: return TextAlignment.center
    }
}

@MainActor
func value_TypesettingLanguage(_ id: Int, _ tokens: RenderContext) -> TypesettingLanguage {
    switch id {
    default: return TypesettingLanguage.automatic
    }
}

@MainActor
func value_UnitPoint(_ id: Int, _ tokens: RenderContext) -> UnitPoint {
    switch id {
    case 1: return UnitPoint.bottomLeading
    case 2: return UnitPoint.bottomTrailing
    case 3: return UnitPoint.center
    case 4: return UnitPoint.leading
    case 5: return UnitPoint.top
    case 6: return UnitPoint.topLeading
    case 7: return UnitPoint.topTrailing
    case 8: return UnitPoint.trailing
    case 9: return UnitPoint.zero
    default: return UnitPoint.bottom
    }
}

@MainActor
func value_VerticalAlignment(_ id: Int, _ tokens: RenderContext) -> VerticalAlignment {
    switch id {
    case 1: return VerticalAlignment.center
    case 2: return VerticalAlignment.firstTextBaseline
    case 3: return VerticalAlignment.lastTextBaseline
    case 4: return VerticalAlignment.top
    default: return VerticalAlignment.bottom
    }
}

@MainActor
func value_VerticalEdge(_ id: Int, _ tokens: RenderContext) -> VerticalEdge {
    switch id {
    case 1: return VerticalEdge.top
    default: return VerticalEdge.bottom
    }
}

@MainActor
func value_VerticalEdge_Set(_ id: Int, _ tokens: RenderContext) -> VerticalEdge.Set {
    switch id {
    case 1: return VerticalEdge.Set.bottom
    case 2: return VerticalEdge.Set.top
    default: return VerticalEdge.Set.all
    }
}

@MainActor
func value_Visibility(_ id: Int, _ tokens: RenderContext) -> Visibility {
    switch id {
    case 1: return Visibility.hidden
    case 2: return Visibility.visible
    default: return Visibility.automatic
    }
}

@MainActor
func valueArgument_AccessibilityChildBehavior(_ argument: ViewArgument?, _ tokens: RenderContext) -> AccessibilityChildBehavior? {
    switch argument {
    case .int(let id)?: return value_AccessibilityChildBehavior(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_AccessibilityHeadingLevel(_ argument: ViewArgument?, _ tokens: RenderContext) -> AccessibilityHeadingLevel? {
    switch argument {
    case .int(let id)?: return value_AccessibilityHeadingLevel(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_AccessibilityTextContentType(_ argument: ViewArgument?, _ tokens: RenderContext) -> AccessibilityTextContentType? {
    switch argument {
    case .int(let id)?: return value_AccessibilityTextContentType(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Alignment(_ argument: ViewArgument?, _ tokens: RenderContext) -> Alignment? {
    switch argument {
    case .int(let id)?: return value_Alignment(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_AlternatingRowBackgroundBehavior(_ argument: ViewArgument?, _ tokens: RenderContext) -> AlternatingRowBackgroundBehavior? {
    switch argument {
    case .int(let id)?: return value_AlternatingRowBackgroundBehavior(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Angle(_ argument: ViewArgument?, _ tokens: RenderContext) -> Angle? {
    switch argument {
    case .int(let id)?: return value_Angle(id, tokens)
    case .view(let node)?: return valueNode_Angle(node, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Animation(_ argument: ViewArgument?, _ tokens: RenderContext) -> Animation? {
    switch argument {
    case .int(let id)?: return value_Animation(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_AnnotationOverflowResolution(_ argument: ViewArgument?, _ tokens: RenderContext) -> AnnotationOverflowResolution? {
    switch argument {
    case .int(let id)?: return value_AnnotationOverflowResolution(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_AnnotationPosition(_ argument: ViewArgument?, _ tokens: RenderContext) -> AnnotationPosition? {
    switch argument {
    case .int(let id)?: return value_AnnotationPosition(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_AnyShapeStyleValue(_ argument: ViewArgument?, _ tokens: RenderContext) -> AnyShapeStyle? {
    switch argument {
    case .int(let id)?: return value_AnyShapeStyleValue(id, tokens)
    case .view(let node)?: return valueNode_Color(node, tokens).map(AnyShapeStyle.init)
    default: return nil
    }
}

@MainActor
func valueArgument_AnyTransition(_ argument: ViewArgument?, _ tokens: RenderContext) -> AnyTransition? {
    switch argument {
    case .int(let id)?: return value_AnyTransition(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Axis(_ argument: ViewArgument?, _ tokens: RenderContext) -> Axis? {
    switch argument {
    case .int(let id)?: return value_Axis(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Axis_Set(_ argument: ViewArgument?, _ tokens: RenderContext) -> Axis.Set? {
    switch argument {
    case .int(let id)?: return value_Axis_Set(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_BadgeProminence(_ argument: ViewArgument?, _ tokens: RenderContext) -> BadgeProminence? {
    switch argument {
    case .int(let id)?: return value_BadgeProminence(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_BlendMode(_ argument: ViewArgument?, _ tokens: RenderContext) -> BlendMode? {
    switch argument {
    case .int(let id)?: return value_BlendMode(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_ButtonBorderShape(_ argument: ViewArgument?, _ tokens: RenderContext) -> ButtonBorderShape? {
    switch argument {
    case .int(let id)?: return value_ButtonBorderShape(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_ButtonRepeatBehavior(_ argument: ViewArgument?, _ tokens: RenderContext) -> ButtonRepeatBehavior? {
    switch argument {
    case .int(let id)?: return value_ButtonRepeatBehavior(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_ButtonRole(_ argument: ViewArgument?, _ tokens: RenderContext) -> ButtonRole? {
    switch argument {
    case .int(let id)?: return value_ButtonRole(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Color(_ argument: ViewArgument?, _ tokens: RenderContext) -> Color? {
    switch argument {
    case .int(let id)?: return value_Color(id, tokens)
    case .view(let node)?: return valueNode_Color(node, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Color_RGBColorSpace(_ argument: ViewArgument?, _ tokens: RenderContext) -> Color.RGBColorSpace? {
    switch argument {
    case .int(let id)?: return value_Color_RGBColorSpace(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_ColorRenderingMode(_ argument: ViewArgument?, _ tokens: RenderContext) -> ColorRenderingMode? {
    switch argument {
    case .int(let id)?: return value_ColorRenderingMode(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_ColorScheme(_ argument: ViewArgument?, _ tokens: RenderContext) -> ColorScheme? {
    switch argument {
    case .int(let id)?: return value_ColorScheme(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_ColorStyleValue(_ argument: ViewArgument?, _ tokens: RenderContext) -> AnyShapeStyle? {
    switch argument {
    case .int(let id)?: return value_ColorStyleValue(id, tokens)
    case .view(let node)?: return valueNode_Color(node, tokens).map(AnyShapeStyle.init)
    default: return nil
    }
}

@MainActor
func valueArgument_ContentMarginPlacement(_ argument: ViewArgument?, _ tokens: RenderContext) -> ContentMarginPlacement? {
    switch argument {
    case .int(let id)?: return value_ContentMarginPlacement(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_ContentMode(_ argument: ViewArgument?, _ tokens: RenderContext) -> ContentMode? {
    switch argument {
    case .int(let id)?: return value_ContentMode(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_ContentShapeKinds(_ argument: ViewArgument?, _ tokens: RenderContext) -> ContentShapeKinds? {
    switch argument {
    case .int(let id)?: return value_ContentShapeKinds(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_ContentTransition(_ argument: ViewArgument?, _ tokens: RenderContext) -> ContentTransition? {
    switch argument {
    case .int(let id)?: return value_ContentTransition(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_ControlSize(_ argument: ViewArgument?, _ tokens: RenderContext) -> ControlSize? {
    switch argument {
    case .int(let id)?: return value_ControlSize(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_DialogSeverity(_ argument: ViewArgument?, _ tokens: RenderContext) -> DialogSeverity? {
    switch argument {
    case .int(let id)?: return value_DialogSeverity(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_DynamicTypeSize(_ argument: ViewArgument?, _ tokens: RenderContext) -> DynamicTypeSize? {
    switch argument {
    case .int(let id)?: return value_DynamicTypeSize(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Edge_Set(_ argument: ViewArgument?, _ tokens: RenderContext) -> Edge.Set? {
    switch argument {
    case .int(let id)?: return value_Edge_Set(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_FileDialogBrowserOptions(_ argument: ViewArgument?, _ tokens: RenderContext) -> FileDialogBrowserOptions? {
    switch argument {
    case .int(let id)?: return value_FileDialogBrowserOptions(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_FocusInteractions(_ argument: ViewArgument?, _ tokens: RenderContext) -> FocusInteractions? {
    switch argument {
    case .int(let id)?: return value_FocusInteractions(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Font(_ argument: ViewArgument?, _ tokens: RenderContext) -> Font? {
    switch argument {
    case .int(let id)?: return value_Font(id, tokens)
    case .view(let node)?: return valueNode_Font(node, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Font_Design(_ argument: ViewArgument?, _ tokens: RenderContext) -> Font.Design? {
    switch argument {
    case .int(let id)?: return value_Font_Design(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Font_Leading(_ argument: ViewArgument?, _ tokens: RenderContext) -> Font.Leading? {
    switch argument {
    case .int(let id)?: return value_Font_Leading(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Font_TextStyle(_ argument: ViewArgument?, _ tokens: RenderContext) -> Font.TextStyle? {
    switch argument {
    case .int(let id)?: return value_Font_TextStyle(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Font_Weight(_ argument: ViewArgument?, _ tokens: RenderContext) -> Font.Weight? {
    switch argument {
    case .int(let id)?: return value_Font_Weight(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Font_Width(_ argument: ViewArgument?, _ tokens: RenderContext) -> Font.Width? {
    switch argument {
    case .int(let id)?: return value_Font_Width(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_HorizontalAlignment(_ argument: ViewArgument?, _ tokens: RenderContext) -> HorizontalAlignment? {
    switch argument {
    case .int(let id)?: return value_HorizontalAlignment(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_HorizontalEdge(_ argument: ViewArgument?, _ tokens: RenderContext) -> HorizontalEdge? {
    switch argument {
    case .int(let id)?: return value_HorizontalEdge(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Image_DynamicRange(_ argument: ViewArgument?, _ tokens: RenderContext) -> Image.DynamicRange? {
    switch argument {
    case .int(let id)?: return value_Image_DynamicRange(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Image_Scale(_ argument: ViewArgument?, _ tokens: RenderContext) -> Image.Scale? {
    switch argument {
    case .int(let id)?: return value_Image_Scale(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_InterpolationMethod(_ argument: ViewArgument?, _ tokens: RenderContext) -> InterpolationMethod? {
    switch argument {
    case .int(let id)?: return value_InterpolationMethod(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_LayoutDirectionBehavior(_ argument: ViewArgument?, _ tokens: RenderContext) -> LayoutDirectionBehavior? {
    switch argument {
    case .int(let id)?: return value_LayoutDirectionBehavior(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_ListItemTint(_ argument: ViewArgument?, _ tokens: RenderContext) -> ListItemTint? {
    switch argument {
    case .int(let id)?: return value_ListItemTint(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_MarkDimension(_ argument: ViewArgument?, _ tokens: RenderContext) -> MarkDimension? {
    switch argument {
    case .int(let id)?: return value_MarkDimension(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_MarkStackingMethod(_ argument: ViewArgument?, _ tokens: RenderContext) -> MarkStackingMethod? {
    switch argument {
    case .int(let id)?: return value_MarkStackingMethod(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_MenuActionDismissBehavior(_ argument: ViewArgument?, _ tokens: RenderContext) -> MenuActionDismissBehavior? {
    switch argument {
    case .int(let id)?: return value_MenuActionDismissBehavior(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_MenuOrder(_ argument: ViewArgument?, _ tokens: RenderContext) -> MenuOrder? {
    switch argument {
    case .int(let id)?: return value_MenuOrder(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_PaletteSelectionEffect(_ argument: ViewArgument?, _ tokens: RenderContext) -> PaletteSelectionEffect? {
    switch argument {
    case .int(let id)?: return value_PaletteSelectionEffect(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_PinnedScrollableViews(_ argument: ViewArgument?, _ tokens: RenderContext) -> PinnedScrollableViews? {
    switch argument {
    case .int(let id)?: return value_PinnedScrollableViews(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Prominence(_ argument: ViewArgument?, _ tokens: RenderContext) -> Prominence? {
    switch argument {
    case .int(let id)?: return value_Prominence(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_RedactionReasons(_ argument: ViewArgument?, _ tokens: RenderContext) -> RedactionReasons? {
    switch argument {
    case .int(let id)?: return value_RedactionReasons(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_RoundedCornerStyle(_ argument: ViewArgument?, _ tokens: RenderContext) -> RoundedCornerStyle? {
    switch argument {
    case .int(let id)?: return value_RoundedCornerStyle(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_SafeAreaRegions(_ argument: ViewArgument?, _ tokens: RenderContext) -> SafeAreaRegions? {
    switch argument {
    case .int(let id)?: return value_SafeAreaRegions(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_ScenePadding(_ argument: ViewArgument?, _ tokens: RenderContext) -> ScenePadding? {
    switch argument {
    case .int(let id)?: return value_ScenePadding(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_ScrollBounceBehavior(_ argument: ViewArgument?, _ tokens: RenderContext) -> ScrollBounceBehavior? {
    switch argument {
    case .int(let id)?: return value_ScrollBounceBehavior(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_ScrollDismissesKeyboardMode(_ argument: ViewArgument?, _ tokens: RenderContext) -> ScrollDismissesKeyboardMode? {
    switch argument {
    case .int(let id)?: return value_ScrollDismissesKeyboardMode(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_ScrollIndicatorVisibility(_ argument: ViewArgument?, _ tokens: RenderContext) -> ScrollIndicatorVisibility? {
    switch argument {
    case .int(let id)?: return value_ScrollIndicatorVisibility(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_ShapeStyleColor(_ argument: ViewArgument?, _ tokens: RenderContext) -> Color? {
    switch argument {
    case .int(let id)?: return value_ShapeStyleColor(id, tokens)
    case .view(let node)?: return valueNode_Color(node, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_SpringLoadingBehavior(_ argument: ViewArgument?, _ tokens: RenderContext) -> SpringLoadingBehavior? {
    switch argument {
    case .int(let id)?: return value_SpringLoadingBehavior(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_SubmitLabel(_ argument: ViewArgument?, _ tokens: RenderContext) -> SubmitLabel? {
    switch argument {
    case .int(let id)?: return value_SubmitLabel(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_SymbolRenderingMode(_ argument: ViewArgument?, _ tokens: RenderContext) -> SymbolRenderingMode? {
    switch argument {
    case .int(let id)?: return value_SymbolRenderingMode(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_SymbolVariants(_ argument: ViewArgument?, _ tokens: RenderContext) -> SymbolVariants? {
    switch argument {
    case .int(let id)?: return value_SymbolVariants(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Text_Case(_ argument: ViewArgument?, _ tokens: RenderContext) -> Text.Case? {
    switch argument {
    case .int(let id)?: return value_Text_Case(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Text_LineStyle_Pattern(_ argument: ViewArgument?, _ tokens: RenderContext) -> Text.LineStyle.Pattern? {
    switch argument {
    case .int(let id)?: return value_Text_LineStyle_Pattern(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Text_Scale(_ argument: ViewArgument?, _ tokens: RenderContext) -> Text.Scale? {
    switch argument {
    case .int(let id)?: return value_Text_Scale(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Text_TruncationMode(_ argument: ViewArgument?, _ tokens: RenderContext) -> Text.TruncationMode? {
    switch argument {
    case .int(let id)?: return value_Text_TruncationMode(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_TextAlignment(_ argument: ViewArgument?, _ tokens: RenderContext) -> TextAlignment? {
    switch argument {
    case .int(let id)?: return value_TextAlignment(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_TypesettingLanguage(_ argument: ViewArgument?, _ tokens: RenderContext) -> TypesettingLanguage? {
    switch argument {
    case .int(let id)?: return value_TypesettingLanguage(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_UnitPoint(_ argument: ViewArgument?, _ tokens: RenderContext) -> UnitPoint? {
    switch argument {
    case .int(let id)?: return value_UnitPoint(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_VerticalAlignment(_ argument: ViewArgument?, _ tokens: RenderContext) -> VerticalAlignment? {
    switch argument {
    case .int(let id)?: return value_VerticalAlignment(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_VerticalEdge(_ argument: ViewArgument?, _ tokens: RenderContext) -> VerticalEdge? {
    switch argument {
    case .int(let id)?: return value_VerticalEdge(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_VerticalEdge_Set(_ argument: ViewArgument?, _ tokens: RenderContext) -> VerticalEdge.Set? {
    switch argument {
    case .int(let id)?: return value_VerticalEdge_Set(id, tokens)
    default: return nil
    }
}

@MainActor
func valueArgument_Visibility(_ argument: ViewArgument?, _ tokens: RenderContext) -> Visibility? {
    switch argument {
    case .int(let id)?: return value_Visibility(id, tokens)
    default: return nil
    }
}

@MainActor
func valueNode_Angle(_ node: ViewNode, _ tokens: RenderContext) -> Angle? {
    switch node.api {
    case 0: return value0(node, tokens)
    case 1: return value1(node, tokens)
    case 2: return value2(node, tokens)
    case 3: return value3(node, tokens)
    case 4: return value4(node, tokens)
    default: return nil
    }
}

@MainActor
func valueNode_Color(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    switch node.api {
    case 84: return value84(node, tokens)
    case 86: return value86(node, tokens)
    case 87: return value87(node, tokens)
    case 88: return value88(node, tokens)
    case 90: return value90(node, tokens)
    case 92: return value92(node, tokens)
    default: return nil
    }
}

@MainActor
func valueNode_Font(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    switch node.api {
    case 117: return value117(node, tokens)
    case 118: return value118(node, tokens)
    case 119: return value119(node, tokens)
    case 120: return value120(node, tokens)
    case 121: return value121(node, tokens)
    case 122: return value122(node, tokens)
    case 123: return value123(node, tokens)
    case 124: return value124(node, tokens)
    case 125: return value125(node, tokens)
    case 126: return value126(node, tokens)
    case 127: return value127(node, tokens)
    case 128: return value128(node, tokens)
    case 129: return value129(node, tokens)
    case 130: return value130(node, tokens)
    case 131: return value131(node, tokens)
    case 132: return value132(node, tokens)
    case 133: return value133(node, tokens)
    default: return nil
    }
}

@MainActor
func renderText(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    switch node.api {
    case 262: return text262(node, tokens)
    case 263: return text263(node, tokens)
    case 264: return text264(node, tokens)
    case 266: return text266(node, tokens)
    case 267: return text267(node, tokens)
    case 268: return text268(node, tokens)
    case 269: return text269(node, tokens)
    case 270: return text270(node, tokens)
    case 271: return text271(node, tokens)
    case 272: return text272(node, tokens)
    case 273: return text273(node, tokens)
    case 274: return text274(node, tokens)
    case 275: return text275(node, tokens)
    case 276: return text276(node, tokens)
    case 277: return text277(node, tokens)
    case 283: return text283(node, tokens)
    case 284: return text284(node, tokens)
    case 285: return text285(node, tokens)
    case 286: return text286(node, tokens)
    case 287: return text287(node, tokens)
    case 288: return text288(node, tokens)
    case 289: return text289(node, tokens)
    case 290: return text290(node, tokens)
    case 291: return text291(node, tokens)
    case 292: return text292(node, tokens)
    case 293: return text293(node, tokens)
    case 294: return text294(node, tokens)
    case 295: return text295(node, tokens)
    case 296: return text296(node, tokens)
    case 298: return text298(node, tokens)
    case 299: return text299(node, tokens)
    case 300: return text300(node, tokens)
    default: return Text(verbatim: "")
    }
}

@MainActor
func renderView(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.api {
    case 5: return view5(node, tokens)
    case 19: return tokens.control(view19(node, tokens), node)
    case 22: return tokens.control(view22(node, tokens), node)
    case 25: return tokens.control(view25(node, tokens), node)
    case 28: return tokens.control(view28(node, tokens), node)
    case 38: return tokens.control(view38(node, tokens), node)
    case 39: return tokens.control(view39(node, tokens), node)
    case 40: return view40(node, tokens)
    case 43: return tokens.chart(view43(node, tokens))
    case 83: return view83(node, tokens)
    case 84: return view84(node, tokens)
    case 86: return view86(node, tokens)
    case 87: return view87(node, tokens)
    case 88: return view88(node, tokens)
    case 90: return view90(node, tokens)
    case 93: return view93(node, tokens)
    case 94: return view94(node, tokens)
    case 96: return view96(node, tokens)
    case 97: return view97(node, tokens)
    case 99: return view99(node, tokens)
    case 104: return view104(node, tokens)
    case 105: return view105(node, tokens)
    case 106: return view106(node, tokens)
    case 108: return view108(node, tokens)
    case 112: return view112(node, tokens)
    case 114: return view114(node, tokens)
    case 115: return view115(node, tokens)
    case 116: return view116(node, tokens)
    case 135: return view135(node, tokens)
    case 136: return view136(node, tokens)
    case 137: return view137(node, tokens)
    case 138: return view138(node, tokens)
    case 139: return view139(node, tokens)
    case 143: return view143(node, tokens)
    case 145: return view145(node, tokens)
    case 146: return view146(node, tokens)
    case 148: return view148(node, tokens)
    case 154: return view154(node, tokens)
    case 155: return view155(node, tokens)
    case 159: return view159(node, tokens)
    case 160: return view160(node, tokens)
    case 161: return view161(node, tokens)
    case 163: return view163(node, tokens)
    case 165: return view165(node, tokens)
    case 167: return view167(node, tokens)
    case 169: return view169(node, tokens)
    case 170: return view170(node, tokens)
    case 172: return view172(node, tokens)
    case 177: return view177(node, tokens)
    case 178: return view178(node, tokens)
    case 179: return view179(node, tokens)
    case 181: return view181(node, tokens)
    case 182: return view182(node, tokens)
    case 185: return view185(node, tokens)
    case 186: return view186(node, tokens)
    case 187: return view187(node, tokens)
    case 190: return view190(node, tokens)
    case 196: return view196(node, tokens)
    case 207: return view207(node, tokens)
    case 209: return view209(node, tokens)
    case 210: return view210(node, tokens)
    case 213: return view213(node, tokens)
    case 216: return view216(node, tokens)
    case 221: return view221(node, tokens)
    case 224: return view224(node, tokens)
    case 225: return view225(node, tokens)
    case 234: return view234(node, tokens)
    case 244: return view244(node, tokens)
    case 252: return view252(node, tokens)
    case 253: return view253(node, tokens)
    case 254: return view254(node, tokens)
    case 255: return view255(node, tokens)
    case 256: return view256(node, tokens)
    case 257: return view257(node, tokens)
    case 258: return view258(node, tokens)
    case 261: return view261(node, tokens)
    case 301: return tokens.control(view301(node, tokens), node)
    case 302: return tokens.control(view302(node, tokens), node)
    case 314: return tokens.control(view314(node, tokens), node)
    case 315: return tokens.control(view315(node, tokens), node)
    case 333: return tokens.control(view333(node, tokens), node)
    case 334: return tokens.control(view334(node, tokens), node)
    case 339: return tokens.control(view339(node, tokens), node)
    case 345: return tokens.control(view345(node, tokens), node)
    case 356: return tokens.control(view356(node, tokens), node)
    case 359: return view359(node, tokens)
    case 360: return view360(node, tokens)
    case 361: return view361(node, tokens)
    case 362: return view362(node, tokens)
    case 363: return view363(node, tokens)
    case 364: return view364(node, tokens)
    case 365: return view365(node, tokens)
    case 366: return view366(node, tokens)
    case 367: return view367(node, tokens)
    case 368: return view368(node, tokens)
    case 369: return view369(node, tokens)
    case 370: return view370(node, tokens)
    case 371: return view371(node, tokens)
    case 372: return view372(node, tokens)
    case 373: return view373(node, tokens)
    case 376: return view376(node, tokens)
    case 378: return view378(node, tokens)
    case 380: return view380(node, tokens)
    case 381: return view381(node, tokens)
    case 383: return view383(node, tokens)
    case 384: return view384(node, tokens)
    case 385: return view385(node, tokens)
    case 387: return view387(node, tokens)
    case 388: return view388(node, tokens)
    case 389: return view389(node, tokens)
    case 390: return view390(node, tokens)
    case 392: return view392(node, tokens)
    case 393: return view393(node, tokens)
    case 394: return view394(node, tokens)
    case 395: return view395(node, tokens)
    case 396: return view396(node, tokens)
    case 397: return view397(node, tokens)
    case 398: return view398(node, tokens)
    case 399: return view399(node, tokens)
    case 400: return view400(node, tokens)
    case 401: return view401(node, tokens)
    case 402: return view402(node, tokens)
    case 403: return view403(node, tokens)
    case 404: return view404(node, tokens)
    case 405: return view405(node, tokens)
    case 407: return view407(node, tokens)
    case 408: return view408(node, tokens)
    case 410: return view410(node, tokens)
    case 411: return view411(node, tokens)
    case 413: return view413(node, tokens)
    case 414: return view414(node, tokens)
    case 416: return view416(node, tokens)
    case 417: return view417(node, tokens)
    case 418: return view418(node, tokens)
    case 419: return view419(node, tokens)
    case 420: return view420(node, tokens)
    case 421: return view421(node, tokens)
    case 422: return view422(node, tokens)
    case 423: return view423(node, tokens)
    case 424: return view424(node, tokens)
    case 426: return view426(node, tokens)
    case 427: return view427(node, tokens)
    case 428: return view428(node, tokens)
    case 431: return view431(node, tokens)
    case 432: return view432(node, tokens)
    case 433: return view433(node, tokens)
    case 434: return view434(node, tokens)
    case 435: return view435(node, tokens)
    case 436: return view436(node, tokens)
    case 437: return view437(node, tokens)
    case 438: return view438(node, tokens)
    case 439: return view439(node, tokens)
    case 440: return view440(node, tokens)
    case 441: return view441(node, tokens)
    case 443: return view443(node, tokens)
    case 444: return view444(node, tokens)
    case 445: return view445(node, tokens)
    case 446: return view446(node, tokens)
    case 447: return view447(node, tokens)
    case 450: return view450(node, tokens)
    case 451: return view451(node, tokens)
    case 452: return view452(node, tokens)
    case 453: return view453(node, tokens)
    case 456: return view456(node, tokens)
    case 457: return view457(node, tokens)
    case 460: return view460(node, tokens)
    case 461: return view461(node, tokens)
    case 462: return view462(node, tokens)
    case 463: return view463(node, tokens)
    case 464: return view464(node, tokens)
    case 465: return view465(node, tokens)
    case 466: return view466(node, tokens)
    case 467: return view467(node, tokens)
    case 468: return view468(node, tokens)
    case 469: return view469(node, tokens)
    case 470: return view470(node, tokens)
    case 471: return view471(node, tokens)
    case 472: return view472(node, tokens)
    case 473: return view473(node, tokens)
    case 474: return view474(node, tokens)
    case 475: return view475(node, tokens)
    case 476: return view476(node, tokens)
    case 477: return view477(node, tokens)
    case 478: return view478(node, tokens)
    case 479: return view479(node, tokens)
    case 480: return view480(node, tokens)
    case 481: return view481(node, tokens)
    case 482: return view482(node, tokens)
    case 483: return view483(node, tokens)
    case 484: return view484(node, tokens)
    case 486: return view486(node, tokens)
    case 487: return view487(node, tokens)
    case 488: return view488(node, tokens)
    case 489: return view489(node, tokens)
    case 490: return view490(node, tokens)
    case 491: return view491(node, tokens)
    case 492: return view492(node, tokens)
    case 493: return view493(node, tokens)
    case 494: return view494(node, tokens)
    case 495: return view495(node, tokens)
    case 496: return view496(node, tokens)
    case 497: return view497(node, tokens)
    case 498: return view498(node, tokens)
    case 499: return view499(node, tokens)
    case 500: return view500(node, tokens)
    case 501: return view501(node, tokens)
    case 503: return view503(node, tokens)
    case 504: return view504(node, tokens)
    case 505: return view505(node, tokens)
    case 506: return view506(node, tokens)
    case 507: return view507(node, tokens)
    case 508: return view508(node, tokens)
    case 509: return view509(node, tokens)
    case 510: return view510(node, tokens)
    case 512: return view512(node, tokens)
    case 513: return view513(node, tokens)
    case 514: return view514(node, tokens)
    case 515: return view515(node, tokens)
    case 516: return view516(node, tokens)
    case 517: return view517(node, tokens)
    case 518: return view518(node, tokens)
    case 519: return view519(node, tokens)
    case 520: return view520(node, tokens)
    case 521: return view521(node, tokens)
    case 522: return view522(node, tokens)
    case 523: return view523(node, tokens)
    case 525: return view525(node, tokens)
    case 526: return view526(node, tokens)
    case 527: return view527(node, tokens)
    case 528: return view528(node, tokens)
    case 530: return view530(node, tokens)
    case 531: return view531(node, tokens)
    case 532: return view532(node, tokens)
    case 533: return view533(node, tokens)
    case 535: return view535(node, tokens)
    case 536: return view536(node, tokens)
    case 538: return view538(node, tokens)
    case 539: return view539(node, tokens)
    case 540: return view540(node, tokens)
    case 541: return view541(node, tokens)
    case 542: return view542(node, tokens)
    case 543: return view543(node, tokens)
    case 544: return view544(node, tokens)
    case 546: return view546(node, tokens)
    case 547: return view547(node, tokens)
    case 548: return view548(node, tokens)
    case 550: return view550(node, tokens)
    case 551: return view551(node, tokens)
    case 552: return view552(node, tokens)
    case 553: return view553(node, tokens)
    case 554: return view554(node, tokens)
    case 555: return view555(node, tokens)
    case 556: return view556(node, tokens)
    case 557: return view557(node, tokens)
    case 558: return view558(node, tokens)
    case 559: return view559(node, tokens)
    case 560: return view560(node, tokens)
    case 561: return view561(node, tokens)
    case 563: return view563(node, tokens)
    case 564: return view564(node, tokens)
    case 566: return view566(node, tokens)
    case 567: return view567(node, tokens)
    case 568: return view568(node, tokens)
    case 569: return view569(node, tokens)
    case 570: return view570(node, tokens)
    case 571: return view571(node, tokens)
    case 572: return view572(node, tokens)
    case 573: return view573(node, tokens)
    case 574: return view574(node, tokens)
    case 575: return view575(node, tokens)
    case 576: return view576(node, tokens)
    case 577: return view577(node, tokens)
    case 578: return view578(node, tokens)
    case 579: return view579(node, tokens)
    case 580: return view580(node, tokens)
    case 581: return view581(node, tokens)
    case 582: return view582(node, tokens)
    case 583: return view583(node, tokens)
    case 584: return view584(node, tokens)
    case 585: return view585(node, tokens)
    case 586: return view586(node, tokens)
    case 588: return view588(node, tokens)
    case 589: return view589(node, tokens)
    case 590: return view590(node, tokens)
    case 591: return view591(node, tokens)
    case 595: return view595(node, tokens)
    case 596: return view596(node, tokens)
    case 597: return view597(node, tokens)
    case 598: return view598(node, tokens)
    case 599: return view599(node, tokens)
    case 600: return view600(node, tokens)
    default: return AnyView(SpecialView(node: node, tokens: tokens))
    }
}

@MainActor
func renderChartContent(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch node.api {
    case 6: return chart6(node, tokens)
    case 7: return chart7(node, tokens)
    case 8: return chart8(node, tokens)
    case 9: return chart9(node, tokens)
    case 10: return chart10(node, tokens)
    case 11: return chart11(node, tokens)
    case 12: return chart12(node, tokens)
    case 13: return chart13(node, tokens)
    case 14: return chart14(node, tokens)
    case 15: return chart15(node, tokens)
    case 16: return chart16(node, tokens)
    case 17: return chart17(node, tokens)
    case 18: return chart18(node, tokens)
    case 44: return chart44(node, tokens)
    case 45: return chart45(node, tokens)
    case 46: return chart46(node, tokens)
    case 47: return chart47(node, tokens)
    case 49: return chart49(node, tokens)
    case 50: return chart50(node, tokens)
    case 52: return chart52(node, tokens)
    case 54: return chart54(node, tokens)
    case 56: return chart56(node, tokens)
    case 57: return chart57(node, tokens)
    case 58: return chart58(node, tokens)
    case 59: return chart59(node, tokens)
    case 61: return chart61(node, tokens)
    case 62: return chart62(node, tokens)
    case 63: return chart63(node, tokens)
    case 64: return chart64(node, tokens)
    case 66: return chart66(node, tokens)
    case 67: return chart67(node, tokens)
    case 69: return chart69(node, tokens)
    case 70: return chart70(node, tokens)
    case 71: return chart71(node, tokens)
    case 72: return chart72(node, tokens)
    case 73: return chart73(node, tokens)
    case 74: return chart74(node, tokens)
    case 75: return chart75(node, tokens)
    case 77: return chart77(node, tokens)
    case 78: return chart78(node, tokens)
    case 79: return chart79(node, tokens)
    case 81: return chart81(node, tokens)
    case 82: return chart82(node, tokens)
    case 188: return chart188(node, tokens)
    case 189: return chart189(node, tokens)
    case 231: return chart231(node, tokens)
    case 232: return chart232(node, tokens)
    case 233: return chart233(node, tokens)
    case 235: return chart235(node, tokens)
    case 236: return chart236(node, tokens)
    case 237: return chart237(node, tokens)
    case 238: return chart238(node, tokens)
    case 239: return chart239(node, tokens)
    case 240: return chart240(node, tokens)
    case 241: return chart241(node, tokens)
    case 242: return chart242(node, tokens)
    case 243: return chart243(node, tokens)
    case 246: return chart246(node, tokens)
    case 247: return chart247(node, tokens)
    case 248: return chart248(node, tokens)
    case 249: return chart249(node, tokens)
    case 250: return chart250(node, tokens)
    case 251: return chart251(node, tokens)
    default: return specialChartContent(node, tokens)
    }
}

@MainActor
func shapeArgument(_ node: ViewNode, _ tokens: RenderContext) -> AnyShape {
    switch node.api {
    case 5: return AnyShape(shape5(node, tokens))
    case 40: return AnyShape(shape40(node, tokens))
    case 83: return AnyShape(shape83(node, tokens))
    case 93: return AnyShape(shape93(node, tokens))
    case 115: return AnyShape(shape115(node, tokens))
    case 225: return AnyShape(shape225(node, tokens))
    case 234: return AnyShape(shape234(node, tokens))
    case 244: return AnyShape(shape244(node, tokens))
    case 359: return AnyShape(shape359(node, tokens))
    default: return AnyShape(Rectangle())
    }
}

@MainActor @inline(never)
private func shape5(_ node: ViewNode, _ tokens: RenderContext) -> AnyShape {
    AnyShape(shapeArgument(node.view(0), tokens))
}

@MainActor @inline(never)
private func shape40(_ node: ViewNode, _ tokens: RenderContext) -> Capsule {
    Capsule(style: (valueArgument_RoundedCornerStyle(node.argumentValue(0), tokens) ?? .continuous))
}

@MainActor @inline(never)
private func shape83(_ node: ViewNode, _ tokens: RenderContext) -> Circle {
    Circle()
}

@MainActor @inline(never)
private func shape93(_ node: ViewNode, _ tokens: RenderContext) -> ContainerRelativeShape {
    ContainerRelativeShape()
}

@MainActor @inline(never)
private func shape115(_ node: ViewNode, _ tokens: RenderContext) -> Ellipse {
    Ellipse()
}

@MainActor @inline(never)
private func shape225(_ node: ViewNode, _ tokens: RenderContext) -> Path {
    Path()
}

@MainActor @inline(never)
private func shape234(_ node: ViewNode, _ tokens: RenderContext) -> Rectangle {
    Rectangle()
}

@MainActor @inline(never)
private func shape244(_ node: ViewNode, _ tokens: RenderContext) -> RoundedRectangle {
    RoundedRectangle(cornerRadius: (node.cgFloat(0) ?? 0), style: (valueArgument_RoundedCornerStyle(node.argumentValue(1), tokens) ?? .continuous))
}

@MainActor @inline(never)
private func shape359(_ node: ViewNode, _ tokens: RenderContext) -> UnevenRoundedRectangle {
    UnevenRoundedRectangle(topLeadingRadius: (node.cgFloat(0) ?? 0), bottomLeadingRadius: (node.cgFloat(1) ?? 0), bottomTrailingRadius: (node.cgFloat(2) ?? 0), topTrailingRadius: (node.cgFloat(3) ?? 0), style: (valueArgument_RoundedCornerStyle(node.argumentValue(4), tokens) ?? .continuous))
}

@MainActor @inline(never)
private func value0(_ node: ViewNode, _ tokens: RenderContext) -> Angle? {
    Angle.degrees((node.double(0) ?? 0))
}

@MainActor @inline(never)
private func value1(_ node: ViewNode, _ tokens: RenderContext) -> Angle? {
    Angle()
}

@MainActor @inline(never)
private func value2(_ node: ViewNode, _ tokens: RenderContext) -> Angle? {
    Angle(degrees: (node.double(0) ?? 0))
}

@MainActor @inline(never)
private func value3(_ node: ViewNode, _ tokens: RenderContext) -> Angle? {
    Angle(radians: (node.double(0) ?? 0))
}

@MainActor @inline(never)
private func value4(_ node: ViewNode, _ tokens: RenderContext) -> Angle? {
    Angle.radians((node.double(0) ?? 0))
}

@MainActor @inline(never)
private func view5(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(AnyShape(shapeArgument(node.view(0), tokens)))
}

@MainActor @inline(never)
private func chart6(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1), node.plottableKind(2)) {
    case (.string, .string, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.string, .string, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.string, .string, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.string, .int, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.string, .int, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.string, .int, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.string, .double, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.string, .double, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.string, .double, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.int, .string, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.int, .string, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.int, .string, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.int, .int, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.int, .int, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.int, .int, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.int, .double, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.int, .double, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.int, .double, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.double, .string, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.double, .string, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.double, .string, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.double, .int, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.double, .int, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.double, .int, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.double, .double, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    case (.double, .double, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    default: return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(3), tokens) ?? .standard)))
    }
}

@MainActor @inline(never)
private func chart7(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1)) {
    case (.string, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    case (.string, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    case (.string, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    case (.int, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    case (.int, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    case (.int, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    case (.double, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    case (.double, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    default: return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(2), tokens) ?? .standard)))
    }
}

@MainActor @inline(never)
private func chart8(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1)) {
    case (.string, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self)))
    case (.string, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self)))
    case (.string, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self)))
    case (.int, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self)))
    case (.int, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self)))
    case (.int, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self)))
    case (.double, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self)))
    case (.double, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self)))
    default: return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart9(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1), node.plottableKind(3)) {
    case (.string, .string, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), series: node.plottable(3, as: String.self)))
    case (.string, .string, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), series: node.plottable(3, as: Int.self)))
    case (.string, .string, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), series: node.plottable(3, as: Double.self)))
    case (.string, .int, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), series: node.plottable(3, as: String.self)))
    case (.string, .int, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), series: node.plottable(3, as: Int.self)))
    case (.string, .int, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), series: node.plottable(3, as: Double.self)))
    case (.string, .double, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), series: node.plottable(3, as: String.self)))
    case (.string, .double, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), series: node.plottable(3, as: Int.self)))
    case (.string, .double, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), series: node.plottable(3, as: Double.self)))
    case (.int, .string, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), series: node.plottable(3, as: String.self)))
    case (.int, .string, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), series: node.plottable(3, as: Int.self)))
    case (.int, .string, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), series: node.plottable(3, as: Double.self)))
    case (.int, .int, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), series: node.plottable(3, as: String.self)))
    case (.int, .int, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), series: node.plottable(3, as: Int.self)))
    case (.int, .int, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), series: node.plottable(3, as: Double.self)))
    case (.int, .double, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), series: node.plottable(3, as: String.self)))
    case (.int, .double, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), series: node.plottable(3, as: Int.self)))
    case (.int, .double, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), series: node.plottable(3, as: Double.self)))
    case (.double, .string, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), series: node.plottable(3, as: String.self)))
    case (.double, .string, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), series: node.plottable(3, as: Int.self)))
    case (.double, .string, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), series: node.plottable(3, as: Double.self)))
    case (.double, .int, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), series: node.plottable(3, as: String.self)))
    case (.double, .int, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), series: node.plottable(3, as: Int.self)))
    case (.double, .int, .double): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), series: node.plottable(3, as: Double.self)))
    case (.double, .double, .string): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), series: node.plottable(3, as: String.self)))
    case (.double, .double, .int): return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), series: node.plottable(3, as: Int.self)))
    default: return AnyChartContent(AreaMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), series: node.plottable(3, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart10(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(2)) {
    case (.string, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: String.self)))
    case (.string, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Int.self)))
    case (.string, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Double.self)))
    case (.int, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: String.self)))
    case (.int, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Int.self)))
    case (.int, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Double.self)))
    case (.double, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: String.self)))
    case (.double, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Int.self)))
    default: return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart11(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(2), node.plottableKind(3)) {
    case (.string, .string, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: String.self), series: node.plottable(3, as: String.self)))
    case (.string, .string, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: String.self), series: node.plottable(3, as: Int.self)))
    case (.string, .string, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: String.self), series: node.plottable(3, as: Double.self)))
    case (.string, .int, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Int.self), series: node.plottable(3, as: String.self)))
    case (.string, .int, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Int.self), series: node.plottable(3, as: Int.self)))
    case (.string, .int, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Int.self), series: node.plottable(3, as: Double.self)))
    case (.string, .double, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Double.self), series: node.plottable(3, as: String.self)))
    case (.string, .double, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Double.self), series: node.plottable(3, as: Int.self)))
    case (.string, .double, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Double.self), series: node.plottable(3, as: Double.self)))
    case (.int, .string, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: String.self), series: node.plottable(3, as: String.self)))
    case (.int, .string, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: String.self), series: node.plottable(3, as: Int.self)))
    case (.int, .string, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: String.self), series: node.plottable(3, as: Double.self)))
    case (.int, .int, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Int.self), series: node.plottable(3, as: String.self)))
    case (.int, .int, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Int.self), series: node.plottable(3, as: Int.self)))
    case (.int, .int, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Int.self), series: node.plottable(3, as: Double.self)))
    case (.int, .double, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Double.self), series: node.plottable(3, as: String.self)))
    case (.int, .double, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Double.self), series: node.plottable(3, as: Int.self)))
    case (.int, .double, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Double.self), series: node.plottable(3, as: Double.self)))
    case (.double, .string, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: String.self), series: node.plottable(3, as: String.self)))
    case (.double, .string, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: String.self), series: node.plottable(3, as: Int.self)))
    case (.double, .string, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: String.self), series: node.plottable(3, as: Double.self)))
    case (.double, .int, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Int.self), series: node.plottable(3, as: String.self)))
    case (.double, .int, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Int.self), series: node.plottable(3, as: Int.self)))
    case (.double, .int, .double): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Int.self), series: node.plottable(3, as: Double.self)))
    case (.double, .double, .string): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Double.self), series: node.plottable(3, as: String.self)))
    case (.double, .double, .int): return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Double.self), series: node.plottable(3, as: Int.self)))
    default: return AnyChartContent(AreaMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Double.self), series: node.plottable(3, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart12(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1)) {
    case (.string, .string): return AnyChartContent(BarMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.string, .int): return AnyChartContent(BarMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.string, .double): return AnyChartContent(BarMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.int, .string): return AnyChartContent(BarMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.int, .int): return AnyChartContent(BarMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.int, .double): return AnyChartContent(BarMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.double, .string): return AnyChartContent(BarMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.double, .int): return AnyChartContent(BarMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    default: return AnyChartContent(BarMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    }
}

@MainActor @inline(never)
private func chart13(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(BarMark(x: node.plottable(0, as: String.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.int): return AnyChartContent(BarMark(x: node.plottable(0, as: Int.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    default: return AnyChartContent(BarMark(x: node.plottable(0, as: Double.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    }
}

@MainActor @inline(never)
private func chart14(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1)) {
    case (.string, .string): return AnyChartContent(BarMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .int): return AnyChartContent(BarMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .double): return AnyChartContent(BarMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .string): return AnyChartContent(BarMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .int): return AnyChartContent(BarMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .double): return AnyChartContent(BarMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .string): return AnyChartContent(BarMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .int): return AnyChartContent(BarMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    default: return AnyChartContent(BarMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart15(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(2)) {
    case (.string): return AnyChartContent(BarMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: String.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    case (.int): return AnyChartContent(BarMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Int.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    default: return AnyChartContent(BarMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Double.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic), stacking: (valueArgument_MarkStackingMethod(node.argumentValue(4), tokens) ?? .standard)))
    }
}

@MainActor @inline(never)
private func chart16(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(2)) {
    case (.string): return AnyChartContent(BarMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.plottable(2, as: String.self), yEnd: node.plottable(3, as: String.self)))
    case (.int): return AnyChartContent(BarMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.plottable(2, as: Int.self), yEnd: node.plottable(3, as: Int.self)))
    default: return AnyChartContent(BarMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.plottable(2, as: Double.self), yEnd: node.plottable(3, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart17(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(2)) {
    case (.string, .string): return AnyChartContent(BarMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: String.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .int): return AnyChartContent(BarMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Int.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .double): return AnyChartContent(BarMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Double.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .string): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: String.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .int): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Int.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .double): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Double.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .string): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: String.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .int): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Int.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    default: return AnyChartContent(BarMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Double.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart18(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(BarMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
    case (.int): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
    default: return AnyChartContent(BarMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
    }
}

@MainActor @inline(never)
private func view19(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button((node.key(0) ?? LocalizedStringKey("")), action: { tokens.perform(node.action(1)) }))
}

@MainActor @inline(never)
private func view22(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button((node.key(0) ?? LocalizedStringKey("")), role: valueArgument_ButtonRole(node.argumentValue(1), tokens), action: { tokens.perform(node.action(2)) }))
}

@MainActor @inline(never)
private func view25(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button((node.string(0) ?? ""), action: { tokens.perform(node.action(1)) }))
}

@MainActor @inline(never)
private func view28(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button((node.string(0) ?? ""), role: valueArgument_ButtonRole(node.argumentValue(1), tokens), action: { tokens.perform(node.action(2)) }))
}

@MainActor @inline(never)
private func view38(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button(action: { tokens.perform(node.action(0)) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view39(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button(role: valueArgument_ButtonRole(node.argumentValue(0), tokens), action: { tokens.perform(node.action(1)) }, label: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view40(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Capsule(style: (valueArgument_RoundedCornerStyle(node.argumentValue(0), tokens) ?? .continuous)))
}

@MainActor @inline(never)
private func view43(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Chart(content: { ChartChildren(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart44(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityHidden((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func chart45(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityIdentifier((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func chart46(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityLabel((node.key(1) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func chart47(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityLabel((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func chart49(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityValue((node.key(1) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func chart50(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).accessibilityValue((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func chart52(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).alignsMarkStylesWithPlotArea((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func chart54(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).annotation(position: (valueArgument_AnnotationPosition(node.argumentValue(1), tokens) ?? .automatic), alignment: (valueArgument_Alignment(node.argumentValue(2), tokens) ?? .center), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart56(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).annotation(position: (valueArgument_AnnotationPosition(node.argumentValue(1), tokens) ?? .automatic), alignment: (valueArgument_Alignment(node.argumentValue(2), tokens) ?? .center), spacing: node.cgFloat(3), overflowResolution: (valueArgument_AnnotationOverflowResolution(node.argumentValue(4), tokens) ?? value_AnnotationOverflowResolution(0, tokens)), content: { ChildViews(nodes: node.views(5), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart57(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).blur(radius: (node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func chart58(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).clipShape(shapeArgument(node.view(1), tokens)))
}

@MainActor @inline(never)
private func chart59(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).compositingLayer())
}

@MainActor @inline(never)
private func chart61(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).cornerRadius((node.cgFloat(1) ?? 0), style: (valueArgument_RoundedCornerStyle(node.argumentValue(2), tokens) ?? .continuous)))
}

@MainActor @inline(never)
private func chart62(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).foregroundStyle((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
}

@MainActor @inline(never)
private func chart63(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(renderChartContent(node.view(0), tokens).foregroundStyle(by: node.plottable(1, as: String.self)))
    case (.int): return AnyChartContent(renderChartContent(node.view(0), tokens).foregroundStyle(by: node.plottable(1, as: Int.self)))
    default: return AnyChartContent(renderChartContent(node.view(0), tokens).foregroundStyle(by: node.plottable(1, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart64(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).interpolationMethod((valueArgument_InterpolationMethod(node.argumentValue(1), tokens) ?? value_InterpolationMethod(0, tokens))))
}

@MainActor @inline(never)
private func chart66(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(renderChartContent(node.view(0), tokens).lineStyle(by: node.plottable(1, as: String.self)))
    case (.int): return AnyChartContent(renderChartContent(node.view(0), tokens).lineStyle(by: node.plottable(1, as: Int.self)))
    default: return AnyChartContent(renderChartContent(node.view(0), tokens).lineStyle(by: node.plottable(1, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart67(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).mask(content: { ChartChildren(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart69(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).offset(x: (node.cgFloat(1) ?? 0), y: (node.cgFloat(2) ?? 0)))
}

@MainActor @inline(never)
private func chart70(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).offset(x: (node.cgFloat(1) ?? 0), yStart: (node.cgFloat(2) ?? 0), yEnd: (node.cgFloat(3) ?? 0)))
}

@MainActor @inline(never)
private func chart71(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).offset(xStart: (node.cgFloat(1) ?? 0), xEnd: (node.cgFloat(2) ?? 0), y: (node.cgFloat(3) ?? 0)))
}

@MainActor @inline(never)
private func chart72(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).offset(xStart: (node.cgFloat(1) ?? 0), xEnd: (node.cgFloat(2) ?? 0), yStart: (node.cgFloat(3) ?? 0), yEnd: (node.cgFloat(4) ?? 0)))
}

@MainActor @inline(never)
private func chart73(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).opacity((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func chart74(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(renderChartContent(node.view(0), tokens).position(by: node.plottable(1, as: String.self), axis: valueArgument_Axis(node.argumentValue(2), tokens), span: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int): return AnyChartContent(renderChartContent(node.view(0), tokens).position(by: node.plottable(1, as: Int.self), axis: valueArgument_Axis(node.argumentValue(2), tokens), span: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    default: return AnyChartContent(renderChartContent(node.view(0), tokens).position(by: node.plottable(1, as: Double.self), axis: valueArgument_Axis(node.argumentValue(2), tokens), span: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart75(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).shadow(color: (valueArgument_Color(node.argumentValue(1), tokens) ?? Color(.sRGBLinear, white: 0, opacity: 0.33)), radius: (node.cgFloat(2) ?? 0), x: (node.cgFloat(3) ?? 0), y: (node.cgFloat(4) ?? 0)))
}

@MainActor @inline(never)
private func chart77(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(renderChartContent(node.view(0), tokens).symbol(by: node.plottable(1, as: String.self)))
    case (.int): return AnyChartContent(renderChartContent(node.view(0), tokens).symbol(by: node.plottable(1, as: Int.self)))
    default: return AnyChartContent(renderChartContent(node.view(0), tokens).symbol(by: node.plottable(1, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart78(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).symbol(symbol: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart79(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).symbolSize((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func chart81(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(renderChartContent(node.view(0), tokens).symbolSize(by: node.plottable(1, as: String.self)))
    case (.int): return AnyChartContent(renderChartContent(node.view(0), tokens).symbolSize(by: node.plottable(1, as: Int.self)))
    default: return AnyChartContent(renderChartContent(node.view(0), tokens).symbolSize(by: node.plottable(1, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart82(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(renderChartContent(node.view(0), tokens).zIndex((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view83(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Circle())
}

@MainActor @inline(never)
private func view84(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Color((node.string(0) ?? "")))
}

@MainActor @inline(never)
private func value84(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    Color((node.string(0) ?? ""))
}

@MainActor @inline(never)
private func view86(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Color((valueArgument_Color_RGBColorSpace(node.argumentValue(0), tokens) ?? .sRGB), red: (node.double(1) ?? 0), green: (node.double(2) ?? 0), blue: (node.double(3) ?? 0), opacity: (node.double(4) ?? 1)))
}

@MainActor @inline(never)
private func value86(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    Color((valueArgument_Color_RGBColorSpace(node.argumentValue(0), tokens) ?? .sRGB), red: (node.double(1) ?? 0), green: (node.double(2) ?? 0), blue: (node.double(3) ?? 0), opacity: (node.double(4) ?? 1))
}

@MainActor @inline(never)
private func view87(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Color((valueArgument_Color_RGBColorSpace(node.argumentValue(0), tokens) ?? .sRGB), white: (node.double(1) ?? 0), opacity: (node.double(2) ?? 1)))
}

@MainActor @inline(never)
private func value87(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    Color((valueArgument_Color_RGBColorSpace(node.argumentValue(0), tokens) ?? .sRGB), white: (node.double(1) ?? 0), opacity: (node.double(2) ?? 1))
}

@MainActor @inline(never)
private func view88(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Color((valueArgument_ShapeStyleColor(node.argumentValue(0), tokens) ?? value_ShapeStyleColor(0, tokens))))
}

@MainActor @inline(never)
private func value88(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    Color((valueArgument_ShapeStyleColor(node.argumentValue(0), tokens) ?? value_ShapeStyleColor(0, tokens)))
}

@MainActor @inline(never)
private func view90(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Color(hue: (node.double(0) ?? 0), saturation: (node.double(1) ?? 0), brightness: (node.double(2) ?? 0), opacity: (node.double(3) ?? 1)))
}

@MainActor @inline(never)
private func value90(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    Color(hue: (node.double(0) ?? 0), saturation: (node.double(1) ?? 0), brightness: (node.double(2) ?? 0), opacity: (node.double(3) ?? 1))
}

@MainActor @inline(never)
private func value92(_ node: ViewNode, _ tokens: RenderContext) -> Color? {
    valueArgument_Color(node.argumentValue(0), tokens)?.opacity((node.double(1) ?? 0))
}

@MainActor @inline(never)
private func view93(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ContainerRelativeShape())
}

@MainActor @inline(never)
private func view94(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup((node.key(0) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view96(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup((node.key(0) ?? LocalizedStringKey("")), systemImage: (node.string(1) ?? ""), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view97(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view99(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup((node.string(0) ?? ""), systemImage: (node.string(1) ?? ""), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view104(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup(content: { ChildViews(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func view105(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view106(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(DisclosureGroup((node.key(0) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view108(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(DisclosureGroup((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view112(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(DisclosureGroup(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view114(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Divider())
}

@MainActor @inline(never)
private func view115(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Ellipse())
}

@MainActor @inline(never)
private func view116(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(EmptyView())
}

@MainActor @inline(never)
private func value117(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.bold()
}

@MainActor @inline(never)
private func value118(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    Font.custom((node.string(0) ?? ""), fixedSize: (node.cgFloat(1) ?? 0))
}

@MainActor @inline(never)
private func value119(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    Font.custom((node.string(0) ?? ""), size: (node.cgFloat(1) ?? 0))
}

@MainActor @inline(never)
private func value120(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    Font.custom((node.string(0) ?? ""), size: (node.cgFloat(1) ?? 0), relativeTo: (valueArgument_Font_TextStyle(node.argumentValue(2), tokens) ?? value_Font_TextStyle(0, tokens)))
}

@MainActor @inline(never)
private func value121(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.italic()
}

@MainActor @inline(never)
private func value122(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.leading((valueArgument_Font_Leading(node.argumentValue(1), tokens) ?? value_Font_Leading(0, tokens)))
}

@MainActor @inline(never)
private func value123(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.lowercaseSmallCaps()
}

@MainActor @inline(never)
private func value124(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.monospaced()
}

@MainActor @inline(never)
private func value125(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.monospacedDigit()
}

@MainActor @inline(never)
private func value126(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.smallCaps()
}

@MainActor @inline(never)
private func value127(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    Font.system((valueArgument_Font_TextStyle(node.argumentValue(0), tokens) ?? value_Font_TextStyle(0, tokens)), design: (valueArgument_Font_Design(node.argumentValue(1), tokens) ?? .default))
}

@MainActor @inline(never)
private func value128(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    Font.system((valueArgument_Font_TextStyle(node.argumentValue(0), tokens) ?? value_Font_TextStyle(0, tokens)), design: valueArgument_Font_Design(node.argumentValue(1), tokens), weight: valueArgument_Font_Weight(node.argumentValue(2), tokens))
}

@MainActor @inline(never)
private func value129(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    Font.system(size: (node.cgFloat(0) ?? 0), weight: (valueArgument_Font_Weight(node.argumentValue(1), tokens) ?? .regular), design: (valueArgument_Font_Design(node.argumentValue(2), tokens) ?? .default))
}

@MainActor @inline(never)
private func value130(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    Font.system(size: (node.cgFloat(0) ?? 0), weight: valueArgument_Font_Weight(node.argumentValue(1), tokens), design: valueArgument_Font_Design(node.argumentValue(2), tokens))
}

@MainActor @inline(never)
private func value131(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.uppercaseSmallCaps()
}

@MainActor @inline(never)
private func value132(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.weight((valueArgument_Font_Weight(node.argumentValue(1), tokens) ?? value_Font_Weight(0, tokens)))
}

@MainActor @inline(never)
private func value133(_ node: ViewNode, _ tokens: RenderContext) -> Font? {
    valueArgument_Font(node.argumentValue(0), tokens)?.width((valueArgument_Font_Width(node.argumentValue(1), tokens) ?? value_Font_Width(0, tokens)))
}

@MainActor @inline(never)
private func view135(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Form(content: { ChildViews(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func view136(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Grid(alignment: (valueArgument_Alignment(node.argumentValue(0), tokens) ?? .center), horizontalSpacing: node.cgFloat(1), verticalSpacing: node.cgFloat(2), content: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view137(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(GridRow(alignment: valueArgument_VerticalAlignment(node.argumentValue(0), tokens), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view138(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(GroupBox((node.key(0) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view139(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(GroupBox((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view143(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(GroupBox(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view145(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(HStack(alignment: (valueArgument_VerticalAlignment(node.argumentValue(0), tokens) ?? .center), spacing: node.cgFloat(1), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view146(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Image((node.string(0) ?? "")))
}

@MainActor @inline(never)
private func view148(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Image((node.string(0) ?? ""), variableValue: node.double(1)))
}

@MainActor @inline(never)
private func view154(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Image(decorative: (node.string(0) ?? "")))
}

@MainActor @inline(never)
private func view155(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Image(decorative: (node.string(0) ?? ""), variableValue: node.double(1)))
}

@MainActor @inline(never)
private func view159(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Image(systemName: (node.string(0) ?? "")))
}

@MainActor @inline(never)
private func view160(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Image(systemName: (node.string(0) ?? ""), variableValue: node.double(1)))
}

@MainActor @inline(never)
private func view161(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(0)
    switch shape.api {
    case 40: return AnyView(shape40(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 83: return AnyView(shape83(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 93: return AnyView(shape93(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 115: return AnyView(shape115(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 234: return AnyView(shape234(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 244: return AnyView(shape244(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 359: return AnyView(shape359(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view163(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(0)
    switch shape.api {
    case 40: return AnyView(shape40(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 83: return AnyView(shape83(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 93: return AnyView(shape93(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 115: return AnyView(shape115(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 234: return AnyView(shape234(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 244: return AnyView(shape244(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 359: return AnyView(shape359(shape, tokens).strokeBorder((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view165(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(0)
    switch shape.api {
    case 40: return AnyView(shape40(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 83: return AnyView(shape83(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 93: return AnyView(shape93(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 115: return AnyView(shape115(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 234: return AnyView(shape234(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 244: return AnyView(shape244(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    case 359: return AnyView(shape359(shape, tokens).strokeBorder(lineWidth: (node.cgFloat(1) ?? 1), antialiased: (node.bool(2) ?? true)))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view167(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Label((node.key(0) ?? LocalizedStringKey("")), image: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view169(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Label((node.key(0) ?? LocalizedStringKey("")), systemImage: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view170(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Label((node.string(0) ?? ""), image: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view172(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Label((node.string(0) ?? ""), systemImage: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view177(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Label(title: { ChildViews(nodes: node.views(0), tokens: tokens) }, icon: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view178(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LabeledContent((node.key(0) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view179(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LabeledContent((node.key(0) ?? LocalizedStringKey("")), value: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view181(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LabeledContent((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view182(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LabeledContent((node.string(0) ?? ""), value: (node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view185(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LabeledContent(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view186(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LazyHStack(alignment: (valueArgument_VerticalAlignment(node.argumentValue(0), tokens) ?? .center), spacing: node.cgFloat(1), pinnedViews: (valueArgument_PinnedScrollableViews(node.argumentValue(2), tokens) ?? .init()), content: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view187(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LazyVStack(alignment: (valueArgument_HorizontalAlignment(node.argumentValue(0), tokens) ?? .center), spacing: node.cgFloat(1), pinnedViews: (valueArgument_PinnedScrollableViews(node.argumentValue(2), tokens) ?? .init()), content: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func chart188(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1)) {
    case (.string, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self)))
    case (.string, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self)))
    case (.string, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self)))
    case (.int, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self)))
    case (.int, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self)))
    case (.int, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self)))
    case (.double, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self)))
    case (.double, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self)))
    default: return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart189(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1), node.plottableKind(2)) {
    case (.string, .string, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: String.self)))
    case (.string, .string, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Int.self)))
    case (.string, .string, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Double.self)))
    case (.string, .int, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: String.self)))
    case (.string, .int, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Int.self)))
    case (.string, .int, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Double.self)))
    case (.string, .double, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: String.self)))
    case (.string, .double, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Int.self)))
    case (.string, .double, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Double.self)))
    case (.int, .string, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: String.self)))
    case (.int, .string, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Int.self)))
    case (.int, .string, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Double.self)))
    case (.int, .int, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: String.self)))
    case (.int, .int, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Int.self)))
    case (.int, .int, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Double.self)))
    case (.int, .double, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: String.self)))
    case (.int, .double, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Int.self)))
    case (.int, .double, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Double.self)))
    case (.double, .string, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: String.self)))
    case (.double, .string, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Int.self)))
    case (.double, .string, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), series: node.plottable(2, as: Double.self)))
    case (.double, .int, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: String.self)))
    case (.double, .int, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Int.self)))
    case (.double, .int, .double): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), series: node.plottable(2, as: Double.self)))
    case (.double, .double, .string): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: String.self)))
    case (.double, .double, .int): return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Int.self)))
    default: return AnyChartContent(LineMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), series: node.plottable(2, as: Double.self)))
    }
}

@MainActor @inline(never)
private func view190(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Menu((node.key(0) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view196(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Menu((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view207(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Menu(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view209(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(MenuButton((node.key(0) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view210(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(MenuButton((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view213(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(NavigationLink((node.key(0) ?? LocalizedStringKey("")), destination: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view216(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(NavigationLink((node.string(0) ?? ""), destination: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view221(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(NavigationLink(destination: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view224(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(NavigationStack(root: { ChildViews(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func view225(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Path())
}

@MainActor @inline(never)
private func chart231(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(PointMark(x: node.cgFloat(0), y: node.plottable(1, as: String.self)))
    case (.int): return AnyChartContent(PointMark(x: node.cgFloat(0), y: node.plottable(1, as: Int.self)))
    default: return AnyChartContent(PointMark(x: node.cgFloat(0), y: node.plottable(1, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart232(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(PointMark(x: node.plottable(0, as: String.self), y: node.cgFloat(1)))
    case (.int): return AnyChartContent(PointMark(x: node.plottable(0, as: Int.self), y: node.cgFloat(1)))
    default: return AnyChartContent(PointMark(x: node.plottable(0, as: Double.self), y: node.cgFloat(1)))
    }
}

@MainActor @inline(never)
private func chart233(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1)) {
    case (.string, .string): return AnyChartContent(PointMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self)))
    case (.string, .int): return AnyChartContent(PointMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self)))
    case (.string, .double): return AnyChartContent(PointMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self)))
    case (.int, .string): return AnyChartContent(PointMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self)))
    case (.int, .int): return AnyChartContent(PointMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self)))
    case (.int, .double): return AnyChartContent(PointMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self)))
    case (.double, .string): return AnyChartContent(PointMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self)))
    case (.double, .int): return AnyChartContent(PointMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self)))
    default: return AnyChartContent(PointMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self)))
    }
}

@MainActor @inline(never)
private func view234(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Rectangle())
}

@MainActor @inline(never)
private func chart235(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1)) {
    case (.string, .string): return AnyChartContent(RectangleMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .int): return AnyChartContent(RectangleMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .double): return AnyChartContent(RectangleMark(x: node.plottable(0, as: String.self), y: node.plottable(1, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .string): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .int): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .double): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Int.self), y: node.plottable(1, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .string): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .int): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    default: return AnyChartContent(RectangleMark(x: node.plottable(0, as: Double.self), y: node.plottable(1, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(2), tokens) ?? .automatic), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart236(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(RectangleMark(x: node.plottable(0, as: String.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Int.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    default: return AnyChartContent(RectangleMark(x: node.plottable(0, as: Double.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart237(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1)) {
    case (.string, .string): return AnyChartContent(RectangleMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .int): return AnyChartContent(RectangleMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .double): return AnyChartContent(RectangleMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .string): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .int): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .double): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .string): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .int): return AnyChartContent(RectangleMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    default: return AnyChartContent(RectangleMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self), width: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart238(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(2)) {
    case (.string): return AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: String.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int): return AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Int.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    default: return AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Double.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart239(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
}

@MainActor @inline(never)
private func chart240(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(2)) {
    case (.string): return AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.plottable(2, as: String.self), yEnd: node.plottable(3, as: String.self)))
    case (.int): return AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.plottable(2, as: Int.self), yEnd: node.plottable(3, as: Int.self)))
    default: return AnyChartContent(RectangleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), yStart: node.plottable(2, as: Double.self), yEnd: node.plottable(3, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart241(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(2)) {
    case (.string, .string): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: String.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .int): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Int.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.string, .double): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Double.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .string): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: String.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .int): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Int.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.int, .double): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Double.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .string): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: String.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    case (.double, .int): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Int.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    default: return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Double.self), height: (valueArgument_MarkDimension(node.argumentValue(3), tokens) ?? .automatic)))
    }
}

@MainActor @inline(never)
private func chart242(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
    case (.int): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
    default: return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), yStart: node.cgFloat(2), yEnd: node.cgFloat(3)))
    }
}

@MainActor @inline(never)
private func chart243(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(2)) {
    case (.string, .string): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), yStart: node.plottable(2, as: String.self), yEnd: node.plottable(3, as: String.self)))
    case (.string, .int): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), yStart: node.plottable(2, as: Int.self), yEnd: node.plottable(3, as: Int.self)))
    case (.string, .double): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), yStart: node.plottable(2, as: Double.self), yEnd: node.plottable(3, as: Double.self)))
    case (.int, .string): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), yStart: node.plottable(2, as: String.self), yEnd: node.plottable(3, as: String.self)))
    case (.int, .int): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), yStart: node.plottable(2, as: Int.self), yEnd: node.plottable(3, as: Int.self)))
    case (.int, .double): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), yStart: node.plottable(2, as: Double.self), yEnd: node.plottable(3, as: Double.self)))
    case (.double, .string): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), yStart: node.plottable(2, as: String.self), yEnd: node.plottable(3, as: String.self)))
    case (.double, .int): return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), yStart: node.plottable(2, as: Int.self), yEnd: node.plottable(3, as: Int.self)))
    default: return AnyChartContent(RectangleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), yStart: node.plottable(2, as: Double.self), yEnd: node.plottable(3, as: Double.self)))
    }
}

@MainActor @inline(never)
private func view244(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(RoundedRectangle(cornerRadius: (node.cgFloat(0) ?? 0), style: (valueArgument_RoundedCornerStyle(node.argumentValue(1), tokens) ?? .continuous)))
}

@MainActor @inline(never)
private func chart246(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(1)) {
    case (.string): return AnyChartContent(RuleMark(x: node.cgFloat(0), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self)))
    case (.int): return AnyChartContent(RuleMark(x: node.cgFloat(0), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self)))
    default: return AnyChartContent(RuleMark(x: node.cgFloat(0), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart247(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(RuleMark(x: node.plottable(0, as: String.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2)))
    case (.int): return AnyChartContent(RuleMark(x: node.plottable(0, as: Int.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2)))
    default: return AnyChartContent(RuleMark(x: node.plottable(0, as: Double.self), yStart: node.cgFloat(1), yEnd: node.cgFloat(2)))
    }
}

@MainActor @inline(never)
private func chart248(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(1)) {
    case (.string, .string): return AnyChartContent(RuleMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self)))
    case (.string, .int): return AnyChartContent(RuleMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self)))
    case (.string, .double): return AnyChartContent(RuleMark(x: node.plottable(0, as: String.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self)))
    case (.int, .string): return AnyChartContent(RuleMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self)))
    case (.int, .int): return AnyChartContent(RuleMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self)))
    case (.int, .double): return AnyChartContent(RuleMark(x: node.plottable(0, as: Int.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self)))
    case (.double, .string): return AnyChartContent(RuleMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: String.self), yEnd: node.plottable(2, as: String.self)))
    case (.double, .int): return AnyChartContent(RuleMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Int.self), yEnd: node.plottable(2, as: Int.self)))
    default: return AnyChartContent(RuleMark(x: node.plottable(0, as: Double.self), yStart: node.plottable(1, as: Double.self), yEnd: node.plottable(2, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart249(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(2)) {
    case (.string): return AnyChartContent(RuleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: String.self)))
    case (.int): return AnyChartContent(RuleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Int.self)))
    default: return AnyChartContent(RuleMark(xStart: node.cgFloat(0), xEnd: node.cgFloat(1), y: node.plottable(2, as: Double.self)))
    }
}

@MainActor @inline(never)
private func chart250(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0)) {
    case (.string): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.cgFloat(2)))
    case (.int): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.cgFloat(2)))
    default: return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.cgFloat(2)))
    }
}

@MainActor @inline(never)
private func chart251(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {
    switch (node.plottableKind(0), node.plottableKind(2)) {
    case (.string, .string): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: String.self)))
    case (.string, .int): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Int.self)))
    case (.string, .double): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: String.self), xEnd: node.plottable(1, as: String.self), y: node.plottable(2, as: Double.self)))
    case (.int, .string): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: String.self)))
    case (.int, .int): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Int.self)))
    case (.int, .double): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Double.self)))
    case (.double, .string): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: String.self)))
    case (.double, .int): return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Int.self)))
    default: return AnyChartContent(RuleMark(xStart: node.plottable(0, as: Double.self), xEnd: node.plottable(1, as: Double.self), y: node.plottable(2, as: Double.self)))
    }
}

@MainActor @inline(never)
private func view252(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ScrollView((valueArgument_Axis_Set(node.argumentValue(0), tokens) ?? .vertical), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view253(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ScrollView((valueArgument_Axis_Set(node.argumentValue(0), tokens) ?? .vertical), showsIndicators: (node.bool(1) ?? true), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view254(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(0)
    switch shape.api {
    case 5: return AnyView(shape5(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 40: return AnyView(shape40(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 83: return AnyView(shape83(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 93: return AnyView(shape93(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 115: return AnyView(shape115(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 225: return AnyView(shape225(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 234: return AnyView(shape234(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 244: return AnyView(shape244(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    case 359: return AnyView(shape359(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view255(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(0)
    switch shape.api {
    case 5: return AnyView(shape5(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 40: return AnyView(shape40(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 83: return AnyView(shape83(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 93: return AnyView(shape93(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 115: return AnyView(shape115(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 225: return AnyView(shape225(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 234: return AnyView(shape234(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 244: return AnyView(shape244(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    case 359: return AnyView(shape359(shape, tokens).fill((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? AnyShapeStyle(.foreground))))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view256(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(0)
    switch shape.api {
    case 5: return AnyView(shape5(shape, tokens).fill())
    case 40: return AnyView(shape40(shape, tokens).fill())
    case 83: return AnyView(shape83(shape, tokens).fill())
    case 93: return AnyView(shape93(shape, tokens).fill())
    case 115: return AnyView(shape115(shape, tokens).fill())
    case 225: return AnyView(shape225(shape, tokens).fill())
    case 234: return AnyView(shape234(shape, tokens).fill())
    case 244: return AnyView(shape244(shape, tokens).fill())
    case 359: return AnyView(shape359(shape, tokens).fill())
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view257(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(0)
    switch shape.api {
    case 5: return AnyView(shape5(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 40: return AnyView(shape40(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 83: return AnyView(shape83(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 93: return AnyView(shape93(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 115: return AnyView(shape115(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 225: return AnyView(shape225(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 234: return AnyView(shape234(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 244: return AnyView(shape244(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    case 359: return AnyView(shape359(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1)))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view258(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let shape = node.view(0)
    switch shape.api {
    case 5: return AnyView(shape5(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 40: return AnyView(shape40(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 83: return AnyView(shape83(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 93: return AnyView(shape93(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 115: return AnyView(shape115(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 225: return AnyView(shape225(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 234: return AnyView(shape234(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 244: return AnyView(shape244(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    case 359: return AnyView(shape359(shape, tokens).stroke((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), lineWidth: (node.cgFloat(2) ?? 1), antialiased: (node.bool(3) ?? true)))
    default: return AnyView(EmptyView())
    }
}

@MainActor @inline(never)
private func view261(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Spacer(minLength: node.cgFloat(0)))
}

@MainActor @inline(never)
private func text262(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).accessibilityHeading((valueArgument_AccessibilityHeadingLevel(node.argumentValue(1), tokens) ?? value_AccessibilityHeadingLevel(0, tokens)))
}

@MainActor @inline(never)
private func text263(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).accessibilityLabel((node.key(1) ?? LocalizedStringKey("")))
}

@MainActor @inline(never)
private func text264(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).accessibilityLabel((node.string(1) ?? ""))
}

@MainActor @inline(never)
private func text266(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).accessibilityTextContentType((valueArgument_AccessibilityTextContentType(node.argumentValue(1), tokens) ?? value_AccessibilityTextContentType(0, tokens)))
}

@MainActor @inline(never)
private func text267(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).baselineOffset((node.cgFloat(1) ?? 0))
}

@MainActor @inline(never)
private func text268(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).bold()
}

@MainActor @inline(never)
private func text269(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).bold((node.bool(1) ?? false))
}

@MainActor @inline(never)
private func text270(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).font(valueArgument_Font(node.argumentValue(1), tokens))
}

@MainActor @inline(never)
private func text271(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).fontDesign(valueArgument_Font_Design(node.argumentValue(1), tokens))
}

@MainActor @inline(never)
private func text272(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).fontWeight(valueArgument_Font_Weight(node.argumentValue(1), tokens))
}

@MainActor @inline(never)
private func text273(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).fontWidth(valueArgument_Font_Width(node.argumentValue(1), tokens))
}

@MainActor @inline(never)
private func text274(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).foregroundColor(valueArgument_Color(node.argumentValue(1), tokens))
}

@MainActor @inline(never)
private func text275(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).foregroundStyle((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)))
}

@MainActor @inline(never)
private func text276(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    Text((node.key(0) ?? LocalizedStringKey("")), tableName: node.string(1))
}

@MainActor @inline(never)
private func text277(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    Text((node.string(0) ?? ""))
}

@MainActor @inline(never)
private func text283(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    Text(verbatim: (node.string(0) ?? ""))
}

@MainActor @inline(never)
private func text284(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).italic()
}

@MainActor @inline(never)
private func text285(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).italic((node.bool(1) ?? false))
}

@MainActor @inline(never)
private func text286(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).kerning((node.cgFloat(1) ?? 0))
}

@MainActor @inline(never)
private func text287(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).monospaced((node.bool(1) ?? true))
}

@MainActor @inline(never)
private func text288(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).monospacedDigit()
}

@MainActor @inline(never)
private func text289(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).speechAdjustedPitch((node.double(1) ?? 0))
}

@MainActor @inline(never)
private func text290(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).speechAlwaysIncludesPunctuation((node.bool(1) ?? true))
}

@MainActor @inline(never)
private func text291(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).speechAnnouncementsQueued((node.bool(1) ?? true))
}

@MainActor @inline(never)
private func text292(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).speechSpellsOutCharacters((node.bool(1) ?? true))
}

@MainActor @inline(never)
private func text293(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).strikethrough((node.bool(1) ?? true), color: valueArgument_Color(node.argumentValue(2), tokens))
}

@MainActor @inline(never)
private func text294(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).strikethrough((node.bool(1) ?? true), pattern: (valueArgument_Text_LineStyle_Pattern(node.argumentValue(2), tokens) ?? value_Text_LineStyle_Pattern(0, tokens)), color: valueArgument_Color(node.argumentValue(3), tokens))
}

@MainActor @inline(never)
private func text295(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).textScale((valueArgument_Text_Scale(node.argumentValue(1), tokens) ?? value_Text_Scale(0, tokens)), isEnabled: (node.bool(2) ?? true))
}

@MainActor @inline(never)
private func text296(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).tracking((node.cgFloat(1) ?? 0))
}

@MainActor @inline(never)
private func text298(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).typesettingLanguage((valueArgument_TypesettingLanguage(node.argumentValue(1), tokens) ?? value_TypesettingLanguage(0, tokens)), isEnabled: (node.bool(2) ?? true))
}

@MainActor @inline(never)
private func text299(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).underline((node.bool(1) ?? true), color: valueArgument_Color(node.argumentValue(2), tokens))
}

@MainActor @inline(never)
private func text300(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).underline((node.bool(1) ?? true), pattern: (valueArgument_Text_LineStyle_Pattern(node.argumentValue(2), tokens) ?? value_Text_LineStyle_Pattern(0, tokens)), color: valueArgument_Color(node.argumentValue(3), tokens))
}

@MainActor @inline(never)
private func view301(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField((node.key(0) ?? LocalizedStringKey("")), text: (tokens.stringBinding(node, 1) ?? Binding.constant(""))))
}

@MainActor @inline(never)
private func view302(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField((node.key(0) ?? LocalizedStringKey("")), text: (tokens.stringBinding(node, 1) ?? Binding.constant("")), axis: (valueArgument_Axis(node.argumentValue(2), tokens) ?? value_Axis(0, tokens))))
}

@MainActor @inline(never)
private func view314(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField((node.string(0) ?? ""), text: (tokens.stringBinding(node, 1) ?? Binding.constant(""))))
}

@MainActor @inline(never)
private func view315(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField((node.string(0) ?? ""), text: (tokens.stringBinding(node, 1) ?? Binding.constant("")), axis: (valueArgument_Axis(node.argumentValue(2), tokens) ?? value_Axis(0, tokens))))
}

@MainActor @inline(never)
private func view333(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField(text: (tokens.stringBinding(node, 0) ?? Binding.constant("")), axis: (valueArgument_Axis(node.argumentValue(2), tokens) ?? value_Axis(0, tokens)), label: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view334(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField(text: (tokens.stringBinding(node, 0) ?? Binding.constant("")), label: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view339(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Toggle((node.key(0) ?? LocalizedStringKey("")), isOn: (tokens.boolBinding(node, 1) ?? Binding.constant(false))))
}

@MainActor @inline(never)
private func view345(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Toggle((node.string(0) ?? ""), isOn: (tokens.boolBinding(node, 1) ?? Binding.constant(false))))
}

@MainActor @inline(never)
private func view356(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Toggle(isOn: (tokens.boolBinding(node, 0) ?? Binding.constant(false)), label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view359(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(UnevenRoundedRectangle(topLeadingRadius: (node.cgFloat(0) ?? 0), bottomLeadingRadius: (node.cgFloat(1) ?? 0), bottomTrailingRadius: (node.cgFloat(2) ?? 0), topTrailingRadius: (node.cgFloat(3) ?? 0), style: (valueArgument_RoundedCornerStyle(node.argumentValue(4), tokens) ?? .continuous)))
}

@MainActor @inline(never)
private func view360(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(VStack(alignment: (valueArgument_HorizontalAlignment(node.argumentValue(0), tokens) ?? .center), spacing: node.cgFloat(1), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view361(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accentColor(valueArgument_Color(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view362(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityActions({ ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view363(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityChildren(children: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view364(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityElement(children: (valueArgument_AccessibilityChildBehavior(node.argumentValue(1), tokens) ?? .ignore)))
}

@MainActor @inline(never)
private func view365(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityIgnoresInvertColors((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view366(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityRepresentation(representation: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view367(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityShowsLargeContentViewer())
}

@MainActor @inline(never)
private func view368(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityShowsLargeContentViewer({ ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view369(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).allowedDynamicRange(valueArgument_Image_DynamicRange(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view370(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).allowsHitTesting((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view371(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).allowsTightening((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view372(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).alternatingRowBackgrounds((valueArgument_AlternatingRowBackgroundBehavior(node.argumentValue(1), tokens) ?? .enabled)))
}

@MainActor @inline(never)
private func view373(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).animation(valueArgument_Animation(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view376(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).aspectRatio(node.cgFloat(1), contentMode: (valueArgument_ContentMode(node.argumentValue(2), tokens) ?? value_ContentMode(0, tokens))))
}

@MainActor @inline(never)
private func view378(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).autocorrectionDisabled((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view380(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), ignoresSafeAreaEdges: (valueArgument_Edge_Set(node.argumentValue(2), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view381(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).background((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: shapeArgument(node.view(2), tokens)))
}

@MainActor @inline(never)
private func view383(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).background(alignment: (valueArgument_Alignment(node.argumentValue(1), tokens) ?? .center), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view384(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).background(ignoresSafeAreaEdges: (valueArgument_Edge_Set(node.argumentValue(1), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view385(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).background(in: shapeArgument(node.view(1), tokens)))
}

@MainActor @inline(never)
private func view387(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).backgroundStyle((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
}

@MainActor @inline(never)
private func view388(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).badge((node.int(1) ?? 0)))
}

@MainActor @inline(never)
private func view389(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).badge(node.key(1)))
}

@MainActor @inline(never)
private func view390(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).badge(node.string(1)))
}

@MainActor @inline(never)
private func view392(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).badgeProminence((valueArgument_BadgeProminence(node.argumentValue(1), tokens) ?? value_BadgeProminence(0, tokens))))
}

@MainActor @inline(never)
private func view393(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).baselineOffset((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view394(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).blendMode((valueArgument_BlendMode(node.argumentValue(1), tokens) ?? value_BlendMode(0, tokens))))
}

@MainActor @inline(never)
private func view395(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).blur(radius: (node.cgFloat(1) ?? 0), opaque: (node.bool(2) ?? false)))
}

@MainActor @inline(never)
private func view396(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).bold((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view397(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).border((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), width: (node.cgFloat(2) ?? 1)))
}

@MainActor @inline(never)
private func view398(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).brightness((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view399(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).buttonBorderShape((valueArgument_ButtonBorderShape(node.argumentValue(1), tokens) ?? value_ButtonBorderShape(0, tokens))))
}

@MainActor @inline(never)
private func view400(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).buttonRepeatBehavior((valueArgument_ButtonRepeatBehavior(node.argumentValue(1), tokens) ?? value_ButtonRepeatBehavior(0, tokens))))
}

@MainActor @inline(never)
private func view401(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartLegend((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view402(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartLegend(position: (valueArgument_AnnotationPosition(node.argumentValue(1), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(2), tokens), spacing: node.cgFloat(3)))
}

@MainActor @inline(never)
private func view403(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartLegend(position: (valueArgument_AnnotationPosition(node.argumentValue(1), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(2), tokens), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view404(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartScrollableAxes((valueArgument_Axis_Set(node.argumentValue(1), tokens) ?? value_Axis_Set(0, tokens))))
}

@MainActor @inline(never)
private func view405(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartXAxis((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view407(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartXAxisLabel((node.key(1) ?? LocalizedStringKey("")), position: (valueArgument_AnnotationPosition(node.argumentValue(2), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(3), tokens), spacing: node.cgFloat(4)))
}

@MainActor @inline(never)
private func view408(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartXAxisLabel((node.string(1) ?? ""), position: (valueArgument_AnnotationPosition(node.argumentValue(2), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(3), tokens), spacing: node.cgFloat(4)))
}

@MainActor @inline(never)
private func view410(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartXAxisLabel(position: (valueArgument_AnnotationPosition(node.argumentValue(1), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(2), tokens), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view411(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartYAxis((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view413(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartYAxisLabel((node.key(1) ?? LocalizedStringKey("")), position: (valueArgument_AnnotationPosition(node.argumentValue(2), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(3), tokens), spacing: node.cgFloat(4)))
}

@MainActor @inline(never)
private func view414(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartYAxisLabel((node.string(1) ?? ""), position: (valueArgument_AnnotationPosition(node.argumentValue(2), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(3), tokens), spacing: node.cgFloat(4)))
}

@MainActor @inline(never)
private func view416(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).chartYAxisLabel(position: (valueArgument_AnnotationPosition(node.argumentValue(1), tokens) ?? .automatic), alignment: valueArgument_Alignment(node.argumentValue(2), tokens), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view417(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).clipShape(shapeArgument(node.view(1), tokens)))
}

@MainActor @inline(never)
private func view418(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).clipped(antialiased: (node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view419(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).colorInvert())
}

@MainActor @inline(never)
private func view420(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).colorMultiply((valueArgument_Color(node.argumentValue(1), tokens) ?? value_Color(0, tokens))))
}

@MainActor @inline(never)
private func view421(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).colorScheme((valueArgument_ColorScheme(node.argumentValue(1), tokens) ?? value_ColorScheme(0, tokens))))
}

@MainActor @inline(never)
private func view422(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).compositingGroup())
}

@MainActor @inline(never)
private func view423(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contentMargins((node.cgFloat(1) ?? 0), for: (valueArgument_ContentMarginPlacement(node.argumentValue(2), tokens) ?? .automatic)))
}

@MainActor @inline(never)
private func view424(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contentMargins((valueArgument_Edge_Set(node.argumentValue(1), tokens) ?? .all), node.cgFloat(2), for: (valueArgument_ContentMarginPlacement(node.argumentValue(3), tokens) ?? .automatic)))
}

@MainActor @inline(never)
private func view426(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contentShape(shapeArgument(node.view(1), tokens), eoFill: (node.bool(2) ?? false)))
}

@MainActor @inline(never)
private func view427(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contentShape((valueArgument_ContentShapeKinds(node.argumentValue(1), tokens) ?? value_ContentShapeKinds(0, tokens)), shapeArgument(node.view(2), tokens), eoFill: (node.bool(3) ?? false)))
}

@MainActor @inline(never)
private func view428(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contentTransition((valueArgument_ContentTransition(node.argumentValue(1), tokens) ?? value_ContentTransition(0, tokens))))
}

@MainActor @inline(never)
private func view431(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contextMenu(menuItems: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view432(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contextMenu(menuItems: { ChildViews(nodes: node.views(1), tokens: tokens) }, preview: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view433(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contrast((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view434(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).controlSize((valueArgument_ControlSize(node.argumentValue(1), tokens) ?? value_ControlSize(0, tokens))))
}

@MainActor @inline(never)
private func view435(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).cornerRadius((node.cgFloat(1) ?? 0), antialiased: (node.bool(2) ?? true)))
}

@MainActor @inline(never)
private func view436(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).defaultScrollAnchor(valueArgument_UnitPoint(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view437(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).deleteDisabled((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view438(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).dialogSeverity((valueArgument_DialogSeverity(node.argumentValue(1), tokens) ?? value_DialogSeverity(0, tokens))))
}

@MainActor @inline(never)
private func view439(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).disableAutocorrection(node.bool(1)))
}

@MainActor @inline(never)
private func view440(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).disabled((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view441(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).drawingGroup(opaque: (node.bool(1) ?? false), colorMode: (valueArgument_ColorRenderingMode(node.argumentValue(2), tokens) ?? .nonLinear)))
}

@MainActor @inline(never)
private func view443(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).dynamicTypeSize((valueArgument_DynamicTypeSize(node.argumentValue(1), tokens) ?? value_DynamicTypeSize(0, tokens))))
}

@MainActor @inline(never)
private func view444(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).edgesIgnoringSafeArea((valueArgument_Edge_Set(node.argumentValue(1), tokens) ?? value_Edge_Set(0, tokens))))
}

@MainActor @inline(never)
private func view445(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogBrowserOptions((valueArgument_FileDialogBrowserOptions(node.argumentValue(1), tokens) ?? value_FileDialogBrowserOptions(0, tokens))))
}

@MainActor @inline(never)
private func view446(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogConfirmationLabel((node.key(1) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view447(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogConfirmationLabel((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view450(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogCustomizationID((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view451(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogImportsUnresolvedAliases((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view452(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogMessage((node.key(1) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view453(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogMessage((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view456(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileExporterFilenameLabel((node.key(1) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view457(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileExporterFilenameLabel((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view460(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fixedSize())
}

@MainActor @inline(never)
private func view461(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fixedSize(horizontal: (node.bool(1) ?? false), vertical: (node.bool(2) ?? false)))
}

@MainActor @inline(never)
private func view462(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).flipsForRightToLeftLayoutDirection((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view463(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).focusEffectDisabled((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view464(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).focusSection())
}

@MainActor @inline(never)
private func view465(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).focusable((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view466(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).focusable((node.bool(1) ?? true), interactions: (valueArgument_FocusInteractions(node.argumentValue(2), tokens) ?? value_FocusInteractions(0, tokens))))
}

@MainActor @inline(never)
private func view467(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).font(valueArgument_Font(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view468(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fontDesign(valueArgument_Font_Design(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view469(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fontWeight(valueArgument_Font_Weight(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view470(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fontWidth(valueArgument_Font_Width(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view471(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).foregroundColor(valueArgument_Color(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view472(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).foregroundStyle((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
}

@MainActor @inline(never)
private func view473(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).foregroundStyle((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), (valueArgument_AnyShapeStyleValue(node.argumentValue(2), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
}

@MainActor @inline(never)
private func view474(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).foregroundStyle((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), (valueArgument_AnyShapeStyleValue(node.argumentValue(2), tokens) ?? value_AnyShapeStyleValue(0, tokens)), (valueArgument_AnyShapeStyleValue(node.argumentValue(3), tokens) ?? value_AnyShapeStyleValue(0, tokens))))
}

@MainActor @inline(never)
private func view475(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).frame(minWidth: node.cgFloat(1), idealWidth: node.cgFloat(2), maxWidth: node.cgFloat(3), minHeight: node.cgFloat(4), idealHeight: node.cgFloat(5), maxHeight: node.cgFloat(6), alignment: (valueArgument_Alignment(node.argumentValue(7), tokens) ?? .center)))
}

@MainActor @inline(never)
private func view476(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).frame(width: node.cgFloat(1), height: node.cgFloat(2), alignment: (valueArgument_Alignment(node.argumentValue(3), tokens) ?? .center)))
}

@MainActor @inline(never)
private func view477(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).geometryGroup())
}

@MainActor @inline(never)
private func view478(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).grayscale((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view479(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).gridCellAnchor((valueArgument_UnitPoint(node.argumentValue(1), tokens) ?? value_UnitPoint(0, tokens))))
}

@MainActor @inline(never)
private func view480(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).gridCellUnsizedAxes((valueArgument_Axis_Set(node.argumentValue(1), tokens) ?? value_Axis_Set(0, tokens))))
}

@MainActor @inline(never)
private func view481(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).gridColumnAlignment((valueArgument_HorizontalAlignment(node.argumentValue(1), tokens) ?? value_HorizontalAlignment(0, tokens))))
}

@MainActor @inline(never)
private func view482(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).headerProminence((valueArgument_Prominence(node.argumentValue(1), tokens) ?? value_Prominence(0, tokens))))
}

@MainActor @inline(never)
private func view483(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).help((node.key(1) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view484(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).help((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view486(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).hidden())
}

@MainActor @inline(never)
private func view487(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).horizontalRadioGroupLayout())
}

@MainActor @inline(never)
private func view488(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).hueRotation((valueArgument_Angle(node.argumentValue(1), tokens) ?? value_Angle(0, tokens))))
}

@MainActor @inline(never)
private func view489(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).ignoresSafeArea((valueArgument_SafeAreaRegions(node.argumentValue(1), tokens) ?? .all), edges: (valueArgument_Edge_Set(node.argumentValue(2), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view490(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).imageScale((valueArgument_Image_Scale(node.argumentValue(1), tokens) ?? value_Image_Scale(0, tokens))))
}

@MainActor @inline(never)
private func view491(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).inspectorColumnWidth((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view492(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).inspectorColumnWidth(min: node.cgFloat(1), ideal: (node.cgFloat(2) ?? 0), max: node.cgFloat(3)))
}

@MainActor @inline(never)
private func view493(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).interactionActivityTrackingTag((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view494(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).invalidatableContent((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view495(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).italic((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view496(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).kerning((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view497(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).labelsHidden())
}

@MainActor @inline(never)
private func view498(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).layoutDirectionBehavior((valueArgument_LayoutDirectionBehavior(node.argumentValue(1), tokens) ?? value_LayoutDirectionBehavior(0, tokens))))
}

@MainActor @inline(never)
private func view499(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).layoutPriority((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view500(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).lineLimit((node.int(1) ?? 0), reservesSpace: (node.bool(2) ?? false)))
}

@MainActor @inline(never)
private func view501(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).lineLimit(node.int(1)))
}

@MainActor @inline(never)
private func view503(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).lineSpacing((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view504(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listItemTint(valueArgument_Color(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view505(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listItemTint(valueArgument_ListItemTint(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view506(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listRowSeparator((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens)), edges: (valueArgument_VerticalEdge_Set(node.argumentValue(2), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view507(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listRowSeparatorTint(valueArgument_Color(node.argumentValue(1), tokens), edges: (valueArgument_VerticalEdge_Set(node.argumentValue(2), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view508(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listSectionSeparator((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens)), edges: (valueArgument_VerticalEdge_Set(node.argumentValue(2), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view509(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listSectionSeparatorTint(valueArgument_Color(node.argumentValue(1), tokens), edges: (valueArgument_VerticalEdge_Set(node.argumentValue(2), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view510(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).luminanceToAlpha())
}

@MainActor @inline(never)
private func view512(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).mask(alignment: (valueArgument_Alignment(node.argumentValue(1), tokens) ?? .center), { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view513(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).menuActionDismissBehavior((valueArgument_MenuActionDismissBehavior(node.argumentValue(1), tokens) ?? value_MenuActionDismissBehavior(0, tokens))))
}

@MainActor @inline(never)
private func view514(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).menuIndicator((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view515(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).menuOrder((valueArgument_MenuOrder(node.argumentValue(1), tokens) ?? value_MenuOrder(0, tokens))))
}

@MainActor @inline(never)
private func view516(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).minimumScaleFactor((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view517(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).monospaced((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view518(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).monospacedDigit())
}

@MainActor @inline(never)
private func view519(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).moveDisabled((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view520(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).multilineTextAlignment((valueArgument_TextAlignment(node.argumentValue(1), tokens) ?? value_TextAlignment(0, tokens))))
}

@MainActor @inline(never)
private func view521(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).navigationLinkIndicatorVisibility((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view522(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).navigationSplitViewColumnWidth((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view523(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).navigationSplitViewColumnWidth(min: node.cgFloat(1), ideal: (node.cgFloat(2) ?? 0), max: node.cgFloat(3)))
}

@MainActor @inline(never)
private func view525(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).offset(x: (node.cgFloat(1) ?? 0), y: (node.cgFloat(2) ?? 0)))
}

@MainActor @inline(never)
private func view526(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).onAppear())
}

@MainActor @inline(never)
private func view527(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).onDisappear())
}

@MainActor @inline(never)
private func view528(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).opacity((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view530(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).overlay((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), ignoresSafeAreaEdges: (valueArgument_Edge_Set(node.argumentValue(2), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view531(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).overlay((valueArgument_AnyShapeStyleValue(node.argumentValue(1), tokens) ?? value_AnyShapeStyleValue(0, tokens)), in: shapeArgument(node.view(2), tokens)))
}

@MainActor @inline(never)
private func view532(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).overlay(alignment: (valueArgument_Alignment(node.argumentValue(1), tokens) ?? .center), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view533(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).padding((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view535(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).padding((valueArgument_Edge_Set(node.argumentValue(1), tokens) ?? .all), node.cgFloat(2)))
}

@MainActor @inline(never)
private func view536(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).paletteSelectionEffect((valueArgument_PaletteSelectionEffect(node.argumentValue(1), tokens) ?? value_PaletteSelectionEffect(0, tokens))))
}

@MainActor @inline(never)
private func view538(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).position(x: (node.cgFloat(1) ?? 0), y: (node.cgFloat(2) ?? 0)))
}

@MainActor @inline(never)
private func view539(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).privacySensitive((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view540(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).redacted(reason: (valueArgument_RedactionReasons(node.argumentValue(1), tokens) ?? value_RedactionReasons(0, tokens))))
}

@MainActor @inline(never)
private func view541(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).rotationEffect((valueArgument_Angle(node.argumentValue(1), tokens) ?? value_Angle(0, tokens)), anchor: (valueArgument_UnitPoint(node.argumentValue(2), tokens) ?? .center)))
}

@MainActor @inline(never)
private func view542(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).safeAreaInset(edge: (valueArgument_HorizontalEdge(node.argumentValue(1), tokens) ?? value_HorizontalEdge(0, tokens)), alignment: (valueArgument_VerticalAlignment(node.argumentValue(2), tokens) ?? .center), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view543(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).safeAreaInset(edge: (valueArgument_VerticalEdge(node.argumentValue(1), tokens) ?? value_VerticalEdge(0, tokens)), alignment: (valueArgument_HorizontalAlignment(node.argumentValue(2), tokens) ?? .center), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view544(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).safeAreaPadding((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view546(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).safeAreaPadding((valueArgument_Edge_Set(node.argumentValue(1), tokens) ?? .all), node.cgFloat(2)))
}

@MainActor @inline(never)
private func view547(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).saturation((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view548(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scaleEffect((node.cgFloat(1) ?? 0), anchor: (valueArgument_UnitPoint(node.argumentValue(2), tokens) ?? .center)))
}

@MainActor @inline(never)
private func view550(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scaleEffect(x: (node.cgFloat(1) ?? 1.0), y: (node.cgFloat(2) ?? 1.0), anchor: (valueArgument_UnitPoint(node.argumentValue(3), tokens) ?? .center)))
}

@MainActor @inline(never)
private func view551(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scaledToFill())
}

@MainActor @inline(never)
private func view552(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scaledToFit())
}

@MainActor @inline(never)
private func view553(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scenePadding((valueArgument_Edge_Set(node.argumentValue(1), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view554(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scenePadding((valueArgument_ScenePadding(node.argumentValue(1), tokens) ?? value_ScenePadding(0, tokens)), edges: (valueArgument_Edge_Set(node.argumentValue(2), tokens) ?? .all)))
}

@MainActor @inline(never)
private func view555(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollBounceBehavior((valueArgument_ScrollBounceBehavior(node.argumentValue(1), tokens) ?? value_ScrollBounceBehavior(0, tokens)), axes: (valueArgument_Axis_Set(node.argumentValue(2), tokens) ?? [.vertical])))
}

@MainActor @inline(never)
private func view556(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollClipDisabled((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view557(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollContentBackground((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view558(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollDisabled((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view559(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollDismissesKeyboard((valueArgument_ScrollDismissesKeyboardMode(node.argumentValue(1), tokens) ?? value_ScrollDismissesKeyboardMode(0, tokens))))
}

@MainActor @inline(never)
private func view560(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollIndicators((valueArgument_ScrollIndicatorVisibility(node.argumentValue(1), tokens) ?? value_ScrollIndicatorVisibility(0, tokens)), axes: (valueArgument_Axis_Set(node.argumentValue(2), tokens) ?? [.vertical, .horizontal])))
}

@MainActor @inline(never)
private func view561(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollIndicatorsFlash(onAppear: (node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view563(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollTargetLayout(isEnabled: (node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view564(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).searchCompletion((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view566(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).selectionDisabled((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view567(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).shadow(color: (valueArgument_Color(node.argumentValue(1), tokens) ?? Color(.sRGBLinear, white: 0, opacity: 0.33)), radius: (node.cgFloat(2) ?? 0), x: (node.cgFloat(3) ?? 0), y: (node.cgFloat(4) ?? 0)))
}

@MainActor @inline(never)
private func view568(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).speechAdjustedPitch((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view569(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).speechAlwaysIncludesPunctuation((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view570(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).speechAnnouncementsQueued((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view571(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).speechSpellsOutCharacters((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view572(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).springLoadingBehavior((valueArgument_SpringLoadingBehavior(node.argumentValue(1), tokens) ?? value_SpringLoadingBehavior(0, tokens))))
}

@MainActor @inline(never)
private func view573(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).strikethrough((node.bool(1) ?? true), pattern: (valueArgument_Text_LineStyle_Pattern(node.argumentValue(2), tokens) ?? .solid), color: valueArgument_Color(node.argumentValue(3), tokens)))
}

@MainActor @inline(never)
private func view574(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).submitLabel((valueArgument_SubmitLabel(node.argumentValue(1), tokens) ?? value_SubmitLabel(0, tokens))))
}

@MainActor @inline(never)
private func view575(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).submitScope((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view576(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).swipeActions(edge: (valueArgument_HorizontalEdge(node.argumentValue(1), tokens) ?? .trailing), allowsFullSwipe: (node.bool(2) ?? true), content: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view577(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).symbolEffectsRemoved((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view578(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).symbolRenderingMode(valueArgument_SymbolRenderingMode(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view579(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).symbolVariant((valueArgument_SymbolVariants(node.argumentValue(1), tokens) ?? value_SymbolVariants(0, tokens))))
}

@MainActor @inline(never)
private func view580(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).tabItem({ ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view581(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).tableColumnHeaders((valueArgument_Visibility(node.argumentValue(1), tokens) ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view582(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).textCase(valueArgument_Text_Case(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view583(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).textScale((valueArgument_Text_Scale(node.argumentValue(1), tokens) ?? value_Text_Scale(0, tokens)), isEnabled: (node.bool(2) ?? true)))
}

@MainActor @inline(never)
private func view584(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).tint(valueArgument_Color(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view585(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).tint(valueArgument_ColorStyleValue(node.argumentValue(1), tokens)))
}

@MainActor @inline(never)
private func view586(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).tracking((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view588(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).transition((valueArgument_AnyTransition(node.argumentValue(1), tokens) ?? value_AnyTransition(0, tokens))))
}

@MainActor @inline(never)
private func view589(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).truncationMode((valueArgument_Text_TruncationMode(node.argumentValue(1), tokens) ?? value_Text_TruncationMode(0, tokens))))
}

@MainActor @inline(never)
private func view590(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).typeSelectEquivalent((node.key(1) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view591(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).typeSelectEquivalent((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view595(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).typesettingLanguage((valueArgument_TypesettingLanguage(node.argumentValue(1), tokens) ?? value_TypesettingLanguage(0, tokens)), isEnabled: (node.bool(2) ?? true)))
}

@MainActor @inline(never)
private func view596(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).underline((node.bool(1) ?? true), pattern: (valueArgument_Text_LineStyle_Pattern(node.argumentValue(2), tokens) ?? .solid), color: valueArgument_Color(node.argumentValue(3), tokens)))
}

@MainActor @inline(never)
private func view597(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).unredacted())
}

@MainActor @inline(never)
private func view598(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).zIndex((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view599(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ViewThatFits(in: (valueArgument_Axis_Set(node.argumentValue(0), tokens) ?? [.horizontal, .vertical]), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view600(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ZStack(alignment: (valueArgument_Alignment(node.argumentValue(0), tokens) ?? .center), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}
