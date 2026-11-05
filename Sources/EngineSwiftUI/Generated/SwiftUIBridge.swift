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
func renderText(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    switch node.api {
    case 146: return text146(node, tokens)
    case 147: return text147(node, tokens)
    case 148: return text148(node, tokens)
    case 150: return text150(node, tokens)
    case 151: return text151(node, tokens)
    case 152: return text152(node, tokens)
    case 153: return text153(node, tokens)
    case 154: return text154(node, tokens)
    case 155: return text155(node, tokens)
    case 156: return text156(node, tokens)
    case 157: return text157(node, tokens)
    case 158: return text158(node, tokens)
    case 159: return text159(node, tokens)
    case 160: return text160(node, tokens)
    case 161: return text161(node, tokens)
    case 167: return text167(node, tokens)
    case 168: return text168(node, tokens)
    case 169: return text169(node, tokens)
    case 170: return text170(node, tokens)
    case 171: return text171(node, tokens)
    case 172: return text172(node, tokens)
    case 173: return text173(node, tokens)
    case 174: return text174(node, tokens)
    case 175: return text175(node, tokens)
    case 176: return text176(node, tokens)
    case 177: return text177(node, tokens)
    case 178: return text178(node, tokens)
    case 179: return text179(node, tokens)
    case 180: return text180(node, tokens)
    case 182: return text182(node, tokens)
    case 183: return text183(node, tokens)
    case 184: return text184(node, tokens)
    default: return Text(verbatim: "")
    }
}

@MainActor
func renderView(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.api {
    case 0: return view0(node, tokens)
    case 3: return view3(node, tokens)
    case 6: return view6(node, tokens)
    case 9: return view9(node, tokens)
    case 19: return view19(node, tokens)
    case 20: return view20(node, tokens)
    case 21: return view21(node, tokens)
    case 23: return view23(node, tokens)
    case 24: return view24(node, tokens)
    case 25: return view25(node, tokens)
    case 27: return view27(node, tokens)
    case 29: return view29(node, tokens)
    case 31: return view31(node, tokens)
    case 32: return view32(node, tokens)
    case 34: return view34(node, tokens)
    case 39: return view39(node, tokens)
    case 40: return view40(node, tokens)
    case 41: return view41(node, tokens)
    case 43: return view43(node, tokens)
    case 47: return view47(node, tokens)
    case 49: return view49(node, tokens)
    case 50: return view50(node, tokens)
    case 52: return view52(node, tokens)
    case 53: return view53(node, tokens)
    case 54: return view54(node, tokens)
    case 55: return view55(node, tokens)
    case 56: return view56(node, tokens)
    case 60: return view60(node, tokens)
    case 62: return view62(node, tokens)
    case 63: return view63(node, tokens)
    case 65: return view65(node, tokens)
    case 71: return view71(node, tokens)
    case 72: return view72(node, tokens)
    case 76: return view76(node, tokens)
    case 77: return view77(node, tokens)
    case 88: return view88(node, tokens)
    case 89: return view89(node, tokens)
    case 92: return view92(node, tokens)
    case 96: return view96(node, tokens)
    case 97: return view97(node, tokens)
    case 98: return view98(node, tokens)
    case 99: return view99(node, tokens)
    case 105: return view105(node, tokens)
    case 116: return view116(node, tokens)
    case 118: return view118(node, tokens)
    case 119: return view119(node, tokens)
    case 122: return view122(node, tokens)
    case 125: return view125(node, tokens)
    case 130: return view130(node, tokens)
    case 133: return view133(node, tokens)
    case 134: return view134(node, tokens)
    case 135: return view135(node, tokens)
    case 136: return view136(node, tokens)
    case 139: return view139(node, tokens)
    case 144: return view144(node, tokens)
    case 145: return view145(node, tokens)
    case 185: return view185(node, tokens)
    case 186: return view186(node, tokens)
    case 198: return view198(node, tokens)
    case 199: return view199(node, tokens)
    case 217: return view217(node, tokens)
    case 218: return view218(node, tokens)
    case 223: return view223(node, tokens)
    case 229: return view229(node, tokens)
    case 240: return view240(node, tokens)
    case 242: return view242(node, tokens)
    case 243: return view243(node, tokens)
    case 244: return view244(node, tokens)
    case 245: return view245(node, tokens)
    case 246: return view246(node, tokens)
    case 247: return view247(node, tokens)
    case 248: return view248(node, tokens)
    case 249: return view249(node, tokens)
    case 250: return view250(node, tokens)
    case 251: return view251(node, tokens)
    case 252: return view252(node, tokens)
    case 253: return view253(node, tokens)
    case 254: return view254(node, tokens)
    case 255: return view255(node, tokens)
    case 258: return view258(node, tokens)
    case 260: return view260(node, tokens)
    case 262: return view262(node, tokens)
    case 264: return view264(node, tokens)
    case 265: return view265(node, tokens)
    case 267: return view267(node, tokens)
    case 268: return view268(node, tokens)
    case 269: return view269(node, tokens)
    case 270: return view270(node, tokens)
    case 272: return view272(node, tokens)
    case 273: return view273(node, tokens)
    case 274: return view274(node, tokens)
    case 275: return view275(node, tokens)
    case 276: return view276(node, tokens)
    case 277: return view277(node, tokens)
    case 278: return view278(node, tokens)
    case 279: return view279(node, tokens)
    case 280: return view280(node, tokens)
    case 281: return view281(node, tokens)
    case 282: return view282(node, tokens)
    case 283: return view283(node, tokens)
    case 284: return view284(node, tokens)
    case 285: return view285(node, tokens)
    case 286: return view286(node, tokens)
    case 287: return view287(node, tokens)
    case 289: return view289(node, tokens)
    case 292: return view292(node, tokens)
    case 293: return view293(node, tokens)
    case 294: return view294(node, tokens)
    case 295: return view295(node, tokens)
    case 296: return view296(node, tokens)
    case 297: return view297(node, tokens)
    case 298: return view298(node, tokens)
    case 299: return view299(node, tokens)
    case 300: return view300(node, tokens)
    case 301: return view301(node, tokens)
    case 302: return view302(node, tokens)
    case 304: return view304(node, tokens)
    case 305: return view305(node, tokens)
    case 306: return view306(node, tokens)
    case 307: return view307(node, tokens)
    case 308: return view308(node, tokens)
    case 311: return view311(node, tokens)
    case 312: return view312(node, tokens)
    case 313: return view313(node, tokens)
    case 314: return view314(node, tokens)
    case 317: return view317(node, tokens)
    case 318: return view318(node, tokens)
    case 321: return view321(node, tokens)
    case 322: return view322(node, tokens)
    case 323: return view323(node, tokens)
    case 324: return view324(node, tokens)
    case 325: return view325(node, tokens)
    case 326: return view326(node, tokens)
    case 327: return view327(node, tokens)
    case 328: return view328(node, tokens)
    case 329: return view329(node, tokens)
    case 330: return view330(node, tokens)
    case 331: return view331(node, tokens)
    case 332: return view332(node, tokens)
    case 333: return view333(node, tokens)
    case 334: return view334(node, tokens)
    case 335: return view335(node, tokens)
    case 336: return view336(node, tokens)
    case 337: return view337(node, tokens)
    case 338: return view338(node, tokens)
    case 339: return view339(node, tokens)
    case 340: return view340(node, tokens)
    case 341: return view341(node, tokens)
    case 342: return view342(node, tokens)
    case 343: return view343(node, tokens)
    case 344: return view344(node, tokens)
    case 345: return view345(node, tokens)
    case 347: return view347(node, tokens)
    case 348: return view348(node, tokens)
    case 349: return view349(node, tokens)
    case 350: return view350(node, tokens)
    case 351: return view351(node, tokens)
    case 352: return view352(node, tokens)
    case 353: return view353(node, tokens)
    case 354: return view354(node, tokens)
    case 355: return view355(node, tokens)
    case 356: return view356(node, tokens)
    case 357: return view357(node, tokens)
    case 358: return view358(node, tokens)
    case 359: return view359(node, tokens)
    case 360: return view360(node, tokens)
    case 361: return view361(node, tokens)
    case 362: return view362(node, tokens)
    case 364: return view364(node, tokens)
    case 365: return view365(node, tokens)
    case 366: return view366(node, tokens)
    case 367: return view367(node, tokens)
    case 368: return view368(node, tokens)
    case 369: return view369(node, tokens)
    case 370: return view370(node, tokens)
    case 371: return view371(node, tokens)
    case 373: return view373(node, tokens)
    case 374: return view374(node, tokens)
    case 375: return view375(node, tokens)
    case 376: return view376(node, tokens)
    case 377: return view377(node, tokens)
    case 378: return view378(node, tokens)
    case 379: return view379(node, tokens)
    case 380: return view380(node, tokens)
    case 381: return view381(node, tokens)
    case 382: return view382(node, tokens)
    case 383: return view383(node, tokens)
    case 384: return view384(node, tokens)
    case 386: return view386(node, tokens)
    case 387: return view387(node, tokens)
    case 388: return view388(node, tokens)
    case 389: return view389(node, tokens)
    case 391: return view391(node, tokens)
    case 393: return view393(node, tokens)
    case 394: return view394(node, tokens)
    case 396: return view396(node, tokens)
    case 397: return view397(node, tokens)
    case 399: return view399(node, tokens)
    case 400: return view400(node, tokens)
    case 401: return view401(node, tokens)
    case 402: return view402(node, tokens)
    case 403: return view403(node, tokens)
    case 404: return view404(node, tokens)
    case 405: return view405(node, tokens)
    case 407: return view407(node, tokens)
    case 408: return view408(node, tokens)
    case 409: return view409(node, tokens)
    case 411: return view411(node, tokens)
    case 412: return view412(node, tokens)
    case 413: return view413(node, tokens)
    case 414: return view414(node, tokens)
    case 415: return view415(node, tokens)
    case 416: return view416(node, tokens)
    case 417: return view417(node, tokens)
    case 418: return view418(node, tokens)
    case 419: return view419(node, tokens)
    case 420: return view420(node, tokens)
    case 421: return view421(node, tokens)
    case 422: return view422(node, tokens)
    case 424: return view424(node, tokens)
    case 425: return view425(node, tokens)
    case 427: return view427(node, tokens)
    case 428: return view428(node, tokens)
    case 429: return view429(node, tokens)
    case 430: return view430(node, tokens)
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
    case 442: return view442(node, tokens)
    case 443: return view443(node, tokens)
    case 444: return view444(node, tokens)
    case 445: return view445(node, tokens)
    case 446: return view446(node, tokens)
    case 447: return view447(node, tokens)
    case 449: return view449(node, tokens)
    case 450: return view450(node, tokens)
    case 451: return view451(node, tokens)
    case 452: return view452(node, tokens)
    case 456: return view456(node, tokens)
    case 457: return view457(node, tokens)
    case 458: return view458(node, tokens)
    case 459: return view459(node, tokens)
    case 460: return view460(node, tokens)
    case 461: return view461(node, tokens)
    default: return AnyView(SpecialView(node: node, tokens: tokens))
    }
}

@MainActor @inline(never)
private func view0(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button((node.key(0) ?? LocalizedStringKey("")), action: { tokens.perform(node.action(1)) }))
}

@MainActor @inline(never)
private func view3(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button((node.key(0) ?? LocalizedStringKey("")), role: node.int(1).map { value_ButtonRole($0, tokens) }, action: { tokens.perform(node.action(2)) }))
}

@MainActor @inline(never)
private func view6(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button((node.string(0) ?? ""), action: { tokens.perform(node.action(1)) }))
}

@MainActor @inline(never)
private func view9(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button((node.string(0) ?? ""), role: node.int(1).map { value_ButtonRole($0, tokens) }, action: { tokens.perform(node.action(2)) }))
}

@MainActor @inline(never)
private func view19(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button(action: { tokens.perform(node.action(0)) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view20(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Button(role: node.int(0).map { value_ButtonRole($0, tokens) }, action: { tokens.perform(node.action(1)) }, label: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view21(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Color((node.string(0) ?? "")))
}

@MainActor @inline(never)
private func view23(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Color((node.int(0).map { value_Color_RGBColorSpace($0, tokens) } ?? .sRGB), red: (node.double(1) ?? 0), green: (node.double(2) ?? 0), blue: (node.double(3) ?? 0), opacity: (node.double(4) ?? 1)))
}

@MainActor @inline(never)
private func view24(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Color((node.int(0).map { value_Color_RGBColorSpace($0, tokens) } ?? .sRGB), white: (node.double(1) ?? 0), opacity: (node.double(2) ?? 1)))
}

@MainActor @inline(never)
private func view25(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Color((node.int(0).map { value_ShapeStyleColor($0, tokens) } ?? value_ShapeStyleColor(0, tokens))))
}

@MainActor @inline(never)
private func view27(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Color(hue: (node.double(0) ?? 0), saturation: (node.double(1) ?? 0), brightness: (node.double(2) ?? 0), opacity: (node.double(3) ?? 1)))
}

@MainActor @inline(never)
private func view29(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup((node.key(0) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view31(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup((node.key(0) ?? LocalizedStringKey("")), systemImage: (node.string(1) ?? ""), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view32(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view34(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup((node.string(0) ?? ""), systemImage: (node.string(1) ?? ""), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view39(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup(content: { ChildViews(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func view40(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ControlGroup(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view41(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(DisclosureGroup((node.key(0) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view43(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(DisclosureGroup((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view47(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(DisclosureGroup(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view49(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Divider())
}

@MainActor @inline(never)
private func view50(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(EmptyView())
}

@MainActor @inline(never)
private func view52(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Form(content: { ChildViews(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func view53(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Grid(alignment: (node.int(0).map { value_Alignment($0, tokens) } ?? .center), horizontalSpacing: node.cgFloat(1), verticalSpacing: node.cgFloat(2), content: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view54(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(GridRow(alignment: node.int(0).map { value_VerticalAlignment($0, tokens) }, content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view55(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(GroupBox((node.key(0) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view56(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(GroupBox((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view60(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(GroupBox(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view62(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(HStack(alignment: (node.int(0).map { value_VerticalAlignment($0, tokens) } ?? .center), spacing: node.cgFloat(1), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view63(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Image((node.string(0) ?? "")))
}

@MainActor @inline(never)
private func view65(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Image((node.string(0) ?? ""), variableValue: node.double(1)))
}

@MainActor @inline(never)
private func view71(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Image(decorative: (node.string(0) ?? "")))
}

@MainActor @inline(never)
private func view72(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Image(decorative: (node.string(0) ?? ""), variableValue: node.double(1)))
}

@MainActor @inline(never)
private func view76(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Image(systemName: (node.string(0) ?? "")))
}

@MainActor @inline(never)
private func view77(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Image(systemName: (node.string(0) ?? ""), variableValue: node.double(1)))
}

@MainActor @inline(never)
private func view88(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Label(title: { ChildViews(nodes: node.views(0), tokens: tokens) }, icon: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view89(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LabeledContent((node.key(0) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view92(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LabeledContent((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view96(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LabeledContent(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view97(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LazyHStack(alignment: (node.int(0).map { value_VerticalAlignment($0, tokens) } ?? .center), spacing: node.cgFloat(1), pinnedViews: (node.int(2).map { value_PinnedScrollableViews($0, tokens) } ?? .init()), content: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view98(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(LazyVStack(alignment: (node.int(0).map { value_HorizontalAlignment($0, tokens) } ?? .center), spacing: node.cgFloat(1), pinnedViews: (node.int(2).map { value_PinnedScrollableViews($0, tokens) } ?? .init()), content: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view99(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Menu((node.key(0) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view105(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Menu((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view116(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Menu(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view118(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(MenuButton((node.key(0) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view119(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(MenuButton((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view122(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(NavigationLink((node.key(0) ?? LocalizedStringKey("")), destination: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view125(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(NavigationLink((node.string(0) ?? ""), destination: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view130(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(NavigationLink(destination: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view133(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(NavigationStack(root: { ChildViews(nodes: node.views(0), tokens: tokens) }))
}

@MainActor @inline(never)
private func view134(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ScrollView((node.int(0).map { value_Axis_Set($0, tokens) } ?? .vertical), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view135(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ScrollView((node.int(0).map { value_Axis_Set($0, tokens) } ?? .vertical), showsIndicators: (node.bool(1) ?? true), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view136(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(SecureField((node.key(0) ?? LocalizedStringKey("")), text: (tokens.stringBinding(node, 1) ?? Binding.constant(""))))
}

@MainActor @inline(never)
private func view139(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(SecureField((node.string(0) ?? ""), text: (tokens.stringBinding(node, 1) ?? Binding.constant(""))))
}

@MainActor @inline(never)
private func view144(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(SecureField(text: (tokens.stringBinding(node, 0) ?? Binding.constant("")), label: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view145(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Spacer(minLength: node.cgFloat(0)))
}

@MainActor @inline(never)
private func text146(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).accessibilityHeading((node.int(1).map { value_AccessibilityHeadingLevel($0, tokens) } ?? value_AccessibilityHeadingLevel(0, tokens)))
}

@MainActor @inline(never)
private func text147(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).accessibilityLabel((node.key(1) ?? LocalizedStringKey("")))
}

@MainActor @inline(never)
private func text148(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).accessibilityLabel((node.string(1) ?? ""))
}

@MainActor @inline(never)
private func text150(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).accessibilityTextContentType((node.int(1).map { value_AccessibilityTextContentType($0, tokens) } ?? value_AccessibilityTextContentType(0, tokens)))
}

@MainActor @inline(never)
private func text151(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).baselineOffset((node.cgFloat(1) ?? 0))
}

@MainActor @inline(never)
private func text152(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).bold()
}

@MainActor @inline(never)
private func text153(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).bold((node.bool(1) ?? false))
}

@MainActor @inline(never)
private func text154(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).font(node.int(1).map { value_Font($0, tokens) })
}

@MainActor @inline(never)
private func text155(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).fontDesign(node.int(1).map { value_Font_Design($0, tokens) })
}

@MainActor @inline(never)
private func text156(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).fontWeight(node.int(1).map { value_Font_Weight($0, tokens) })
}

@MainActor @inline(never)
private func text157(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).fontWidth(node.int(1).map { value_Font_Width($0, tokens) })
}

@MainActor @inline(never)
private func text158(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).foregroundColor(node.int(1).map { value_Color($0, tokens) })
}

@MainActor @inline(never)
private func text159(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).foregroundStyle((node.int(1).map { value_ShapeStyleColor($0, tokens) } ?? value_ShapeStyleColor(0, tokens)))
}

@MainActor @inline(never)
private func text160(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    Text((node.key(0) ?? LocalizedStringKey("")), tableName: node.string(1))
}

@MainActor @inline(never)
private func text161(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    Text((node.string(0) ?? ""))
}

@MainActor @inline(never)
private func text167(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    Text(verbatim: (node.string(0) ?? ""))
}

@MainActor @inline(never)
private func text168(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).italic()
}

@MainActor @inline(never)
private func text169(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).italic((node.bool(1) ?? false))
}

@MainActor @inline(never)
private func text170(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).kerning((node.cgFloat(1) ?? 0))
}

@MainActor @inline(never)
private func text171(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).monospaced((node.bool(1) ?? true))
}

@MainActor @inline(never)
private func text172(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).monospacedDigit()
}

@MainActor @inline(never)
private func text173(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).speechAdjustedPitch((node.double(1) ?? 0))
}

@MainActor @inline(never)
private func text174(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).speechAlwaysIncludesPunctuation((node.bool(1) ?? true))
}

@MainActor @inline(never)
private func text175(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).speechAnnouncementsQueued((node.bool(1) ?? true))
}

@MainActor @inline(never)
private func text176(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).speechSpellsOutCharacters((node.bool(1) ?? true))
}

@MainActor @inline(never)
private func text177(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).strikethrough((node.bool(1) ?? true), color: node.int(2).map { value_Color($0, tokens) })
}

@MainActor @inline(never)
private func text178(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).strikethrough((node.bool(1) ?? true), pattern: (node.int(2).map { value_Text_LineStyle_Pattern($0, tokens) } ?? value_Text_LineStyle_Pattern(0, tokens)), color: node.int(3).map { value_Color($0, tokens) })
}

@MainActor @inline(never)
private func text179(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).textScale((node.int(1).map { value_Text_Scale($0, tokens) } ?? value_Text_Scale(0, tokens)), isEnabled: (node.bool(2) ?? true))
}

@MainActor @inline(never)
private func text180(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).tracking((node.cgFloat(1) ?? 0))
}

@MainActor @inline(never)
private func text182(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).typesettingLanguage((node.int(1).map { value_TypesettingLanguage($0, tokens) } ?? value_TypesettingLanguage(0, tokens)), isEnabled: (node.bool(2) ?? true))
}

@MainActor @inline(never)
private func text183(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).underline((node.bool(1) ?? true), color: node.int(2).map { value_Color($0, tokens) })
}

@MainActor @inline(never)
private func text184(_ node: ViewNode, _ tokens: RenderContext) -> Text {
    renderText(node.view(0), tokens).underline((node.bool(1) ?? true), pattern: (node.int(2).map { value_Text_LineStyle_Pattern($0, tokens) } ?? value_Text_LineStyle_Pattern(0, tokens)), color: node.int(3).map { value_Color($0, tokens) })
}

@MainActor @inline(never)
private func view185(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField((node.key(0) ?? LocalizedStringKey("")), text: (tokens.stringBinding(node, 1) ?? Binding.constant(""))))
}

@MainActor @inline(never)
private func view186(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField((node.key(0) ?? LocalizedStringKey("")), text: (tokens.stringBinding(node, 1) ?? Binding.constant("")), axis: (node.int(2).map { value_Axis($0, tokens) } ?? value_Axis(0, tokens))))
}

@MainActor @inline(never)
private func view198(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField((node.string(0) ?? ""), text: (tokens.stringBinding(node, 1) ?? Binding.constant(""))))
}

@MainActor @inline(never)
private func view199(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField((node.string(0) ?? ""), text: (tokens.stringBinding(node, 1) ?? Binding.constant("")), axis: (node.int(2).map { value_Axis($0, tokens) } ?? value_Axis(0, tokens))))
}

@MainActor @inline(never)
private func view217(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField(text: (tokens.stringBinding(node, 0) ?? Binding.constant("")), axis: (node.int(2).map { value_Axis($0, tokens) } ?? value_Axis(0, tokens)), label: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view218(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(TextField(text: (tokens.stringBinding(node, 0) ?? Binding.constant("")), label: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view223(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Toggle((node.key(0) ?? LocalizedStringKey("")), isOn: (tokens.boolBinding(node, 1) ?? Binding.constant(false))))
}

@MainActor @inline(never)
private func view229(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Toggle((node.string(0) ?? ""), isOn: (tokens.boolBinding(node, 1) ?? Binding.constant(false))))
}

@MainActor @inline(never)
private func view240(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(Toggle(isOn: (tokens.boolBinding(node, 0) ?? Binding.constant(false)), label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view242(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(VStack(alignment: (node.int(0).map { value_HorizontalAlignment($0, tokens) } ?? .center), spacing: node.cgFloat(1), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view243(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accentColor(node.int(1).map { value_Color($0, tokens) }))
}

@MainActor @inline(never)
private func view244(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityActions({ ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view245(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityChildren(children: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view246(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityElement(children: (node.int(1).map { value_AccessibilityChildBehavior($0, tokens) } ?? .ignore)))
}

@MainActor @inline(never)
private func view247(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityIgnoresInvertColors((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view248(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityRepresentation(representation: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view249(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityShowsLargeContentViewer())
}

@MainActor @inline(never)
private func view250(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).accessibilityShowsLargeContentViewer({ ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view251(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).allowedDynamicRange(node.int(1).map { value_Image_DynamicRange($0, tokens) }))
}

@MainActor @inline(never)
private func view252(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).allowsHitTesting((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view253(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).allowsTightening((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view254(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).alternatingRowBackgrounds((node.int(1).map { value_AlternatingRowBackgroundBehavior($0, tokens) } ?? .enabled)))
}

@MainActor @inline(never)
private func view255(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).animation(node.int(1).map { value_Animation($0, tokens) }))
}

@MainActor @inline(never)
private func view258(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).aspectRatio(node.cgFloat(1), contentMode: (node.int(2).map { value_ContentMode($0, tokens) } ?? value_ContentMode(0, tokens))))
}

@MainActor @inline(never)
private func view260(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).autocorrectionDisabled((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view262(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).background((node.int(1).map { value_ShapeStyleColor($0, tokens) } ?? value_ShapeStyleColor(0, tokens)), ignoresSafeAreaEdges: (node.int(2).map { value_Edge_Set($0, tokens) } ?? .all)))
}

@MainActor @inline(never)
private func view264(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).background(alignment: (node.int(1).map { value_Alignment($0, tokens) } ?? .center), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view265(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).background(ignoresSafeAreaEdges: (node.int(1).map { value_Edge_Set($0, tokens) } ?? .all)))
}

@MainActor @inline(never)
private func view267(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).backgroundStyle((node.int(1).map { value_ShapeStyleColor($0, tokens) } ?? value_ShapeStyleColor(0, tokens))))
}

@MainActor @inline(never)
private func view268(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).badge((node.int(1) ?? 0)))
}

@MainActor @inline(never)
private func view269(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).badge(node.key(1)))
}

@MainActor @inline(never)
private func view270(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).badge(node.string(1)))
}

@MainActor @inline(never)
private func view272(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).badgeProminence((node.int(1).map { value_BadgeProminence($0, tokens) } ?? value_BadgeProminence(0, tokens))))
}

@MainActor @inline(never)
private func view273(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).baselineOffset((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view274(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).blendMode((node.int(1).map { value_BlendMode($0, tokens) } ?? value_BlendMode(0, tokens))))
}

@MainActor @inline(never)
private func view275(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).blur(radius: (node.cgFloat(1) ?? 0), opaque: (node.bool(2) ?? false)))
}

@MainActor @inline(never)
private func view276(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).bold((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view277(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).border((node.int(1).map { value_ShapeStyleColor($0, tokens) } ?? value_ShapeStyleColor(0, tokens)), width: (node.cgFloat(2) ?? 1)))
}

@MainActor @inline(never)
private func view278(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).brightness((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view279(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).buttonBorderShape((node.int(1).map { value_ButtonBorderShape($0, tokens) } ?? value_ButtonBorderShape(0, tokens))))
}

@MainActor @inline(never)
private func view280(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).buttonRepeatBehavior((node.int(1).map { value_ButtonRepeatBehavior($0, tokens) } ?? value_ButtonRepeatBehavior(0, tokens))))
}

@MainActor @inline(never)
private func view281(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).clipped(antialiased: (node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view282(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).colorInvert())
}

@MainActor @inline(never)
private func view283(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).colorMultiply((node.int(1).map { value_Color($0, tokens) } ?? value_Color(0, tokens))))
}

@MainActor @inline(never)
private func view284(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).colorScheme((node.int(1).map { value_ColorScheme($0, tokens) } ?? value_ColorScheme(0, tokens))))
}

@MainActor @inline(never)
private func view285(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).compositingGroup())
}

@MainActor @inline(never)
private func view286(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contentMargins((node.cgFloat(1) ?? 0), for: (node.int(2).map { value_ContentMarginPlacement($0, tokens) } ?? .automatic)))
}

@MainActor @inline(never)
private func view287(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contentMargins((node.int(1).map { value_Edge_Set($0, tokens) } ?? .all), node.cgFloat(2), for: (node.int(3).map { value_ContentMarginPlacement($0, tokens) } ?? .automatic)))
}

@MainActor @inline(never)
private func view289(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contentTransition((node.int(1).map { value_ContentTransition($0, tokens) } ?? value_ContentTransition(0, tokens))))
}

@MainActor @inline(never)
private func view292(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contextMenu(menuItems: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view293(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contextMenu(menuItems: { ChildViews(nodes: node.views(1), tokens: tokens) }, preview: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view294(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).contrast((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view295(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).controlSize((node.int(1).map { value_ControlSize($0, tokens) } ?? value_ControlSize(0, tokens))))
}

@MainActor @inline(never)
private func view296(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).cornerRadius((node.cgFloat(1) ?? 0), antialiased: (node.bool(2) ?? true)))
}

@MainActor @inline(never)
private func view297(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).defaultScrollAnchor(node.int(1).map { value_UnitPoint($0, tokens) }))
}

@MainActor @inline(never)
private func view298(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).deleteDisabled((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view299(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).dialogSeverity((node.int(1).map { value_DialogSeverity($0, tokens) } ?? value_DialogSeverity(0, tokens))))
}

@MainActor @inline(never)
private func view300(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).disableAutocorrection(node.bool(1)))
}

@MainActor @inline(never)
private func view301(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).disabled((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view302(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).drawingGroup(opaque: (node.bool(1) ?? false), colorMode: (node.int(2).map { value_ColorRenderingMode($0, tokens) } ?? .nonLinear)))
}

@MainActor @inline(never)
private func view304(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).dynamicTypeSize((node.int(1).map { value_DynamicTypeSize($0, tokens) } ?? value_DynamicTypeSize(0, tokens))))
}

@MainActor @inline(never)
private func view305(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).edgesIgnoringSafeArea((node.int(1).map { value_Edge_Set($0, tokens) } ?? value_Edge_Set(0, tokens))))
}

@MainActor @inline(never)
private func view306(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogBrowserOptions((node.int(1).map { value_FileDialogBrowserOptions($0, tokens) } ?? value_FileDialogBrowserOptions(0, tokens))))
}

@MainActor @inline(never)
private func view307(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogConfirmationLabel((node.key(1) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view308(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogConfirmationLabel((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view311(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogCustomizationID((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view312(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogImportsUnresolvedAliases((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view313(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogMessage((node.key(1) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view314(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileDialogMessage((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view317(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileExporterFilenameLabel((node.key(1) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view318(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fileExporterFilenameLabel((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view321(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fixedSize())
}

@MainActor @inline(never)
private func view322(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fixedSize(horizontal: (node.bool(1) ?? false), vertical: (node.bool(2) ?? false)))
}

@MainActor @inline(never)
private func view323(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).flipsForRightToLeftLayoutDirection((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view324(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).focusEffectDisabled((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view325(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).focusSection())
}

@MainActor @inline(never)
private func view326(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).focusable((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view327(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).focusable((node.bool(1) ?? true), interactions: (node.int(2).map { value_FocusInteractions($0, tokens) } ?? value_FocusInteractions(0, tokens))))
}

@MainActor @inline(never)
private func view328(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).font(node.int(1).map { value_Font($0, tokens) }))
}

@MainActor @inline(never)
private func view329(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fontDesign(node.int(1).map { value_Font_Design($0, tokens) }))
}

@MainActor @inline(never)
private func view330(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fontWeight(node.int(1).map { value_Font_Weight($0, tokens) }))
}

@MainActor @inline(never)
private func view331(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).fontWidth(node.int(1).map { value_Font_Width($0, tokens) }))
}

@MainActor @inline(never)
private func view332(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).foregroundColor(node.int(1).map { value_Color($0, tokens) }))
}

@MainActor @inline(never)
private func view333(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).foregroundStyle((node.int(1).map { value_ShapeStyleColor($0, tokens) } ?? value_ShapeStyleColor(0, tokens))))
}

@MainActor @inline(never)
private func view334(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).foregroundStyle((node.int(1).map { value_ShapeStyleColor($0, tokens) } ?? value_ShapeStyleColor(0, tokens)), (node.int(2).map { value_ShapeStyleColor($0, tokens) } ?? value_ShapeStyleColor(0, tokens))))
}

@MainActor @inline(never)
private func view335(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).foregroundStyle((node.int(1).map { value_ShapeStyleColor($0, tokens) } ?? value_ShapeStyleColor(0, tokens)), (node.int(2).map { value_ShapeStyleColor($0, tokens) } ?? value_ShapeStyleColor(0, tokens)), (node.int(3).map { value_ShapeStyleColor($0, tokens) } ?? value_ShapeStyleColor(0, tokens))))
}

@MainActor @inline(never)
private func view336(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).frame(minWidth: node.cgFloat(1), idealWidth: node.cgFloat(2), maxWidth: node.cgFloat(3), minHeight: node.cgFloat(4), idealHeight: node.cgFloat(5), maxHeight: node.cgFloat(6), alignment: (node.int(7).map { value_Alignment($0, tokens) } ?? .center)))
}

@MainActor @inline(never)
private func view337(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).frame(width: node.cgFloat(1), height: node.cgFloat(2), alignment: (node.int(3).map { value_Alignment($0, tokens) } ?? .center)))
}

@MainActor @inline(never)
private func view338(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).geometryGroup())
}

@MainActor @inline(never)
private func view339(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).grayscale((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view340(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).gridCellAnchor((node.int(1).map { value_UnitPoint($0, tokens) } ?? value_UnitPoint(0, tokens))))
}

@MainActor @inline(never)
private func view341(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).gridCellUnsizedAxes((node.int(1).map { value_Axis_Set($0, tokens) } ?? value_Axis_Set(0, tokens))))
}

@MainActor @inline(never)
private func view342(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).gridColumnAlignment((node.int(1).map { value_HorizontalAlignment($0, tokens) } ?? value_HorizontalAlignment(0, tokens))))
}

@MainActor @inline(never)
private func view343(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).headerProminence((node.int(1).map { value_Prominence($0, tokens) } ?? value_Prominence(0, tokens))))
}

@MainActor @inline(never)
private func view344(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).help((node.key(1) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view345(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).help((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view347(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).hidden())
}

@MainActor @inline(never)
private func view348(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).horizontalRadioGroupLayout())
}

@MainActor @inline(never)
private func view349(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).hueRotation((node.int(1).map { value_Angle($0, tokens) } ?? value_Angle(0, tokens))))
}

@MainActor @inline(never)
private func view350(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).ignoresSafeArea((node.int(1).map { value_SafeAreaRegions($0, tokens) } ?? .all), edges: (node.int(2).map { value_Edge_Set($0, tokens) } ?? .all)))
}

@MainActor @inline(never)
private func view351(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).imageScale((node.int(1).map { value_Image_Scale($0, tokens) } ?? value_Image_Scale(0, tokens))))
}

@MainActor @inline(never)
private func view352(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).inspectorColumnWidth((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view353(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).inspectorColumnWidth(min: node.cgFloat(1), ideal: (node.cgFloat(2) ?? 0), max: node.cgFloat(3)))
}

@MainActor @inline(never)
private func view354(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).interactionActivityTrackingTag((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view355(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).invalidatableContent((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view356(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).italic((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view357(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).kerning((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view358(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).labelsHidden())
}

@MainActor @inline(never)
private func view359(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).layoutDirectionBehavior((node.int(1).map { value_LayoutDirectionBehavior($0, tokens) } ?? value_LayoutDirectionBehavior(0, tokens))))
}

@MainActor @inline(never)
private func view360(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).layoutPriority((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view361(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).lineLimit((node.int(1) ?? 0), reservesSpace: (node.bool(2) ?? false)))
}

@MainActor @inline(never)
private func view362(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).lineLimit(node.int(1)))
}

@MainActor @inline(never)
private func view364(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).lineSpacing((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view365(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listItemTint(node.int(1).map { value_Color($0, tokens) }))
}

@MainActor @inline(never)
private func view366(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listItemTint(node.int(1).map { value_ListItemTint($0, tokens) }))
}

@MainActor @inline(never)
private func view367(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listRowSeparator((node.int(1).map { value_Visibility($0, tokens) } ?? value_Visibility(0, tokens)), edges: (node.int(2).map { value_VerticalEdge_Set($0, tokens) } ?? .all)))
}

@MainActor @inline(never)
private func view368(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listRowSeparatorTint(node.int(1).map { value_Color($0, tokens) }, edges: (node.int(2).map { value_VerticalEdge_Set($0, tokens) } ?? .all)))
}

@MainActor @inline(never)
private func view369(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listSectionSeparator((node.int(1).map { value_Visibility($0, tokens) } ?? value_Visibility(0, tokens)), edges: (node.int(2).map { value_VerticalEdge_Set($0, tokens) } ?? .all)))
}

@MainActor @inline(never)
private func view370(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).listSectionSeparatorTint(node.int(1).map { value_Color($0, tokens) }, edges: (node.int(2).map { value_VerticalEdge_Set($0, tokens) } ?? .all)))
}

@MainActor @inline(never)
private func view371(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).luminanceToAlpha())
}

@MainActor @inline(never)
private func view373(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).mask(alignment: (node.int(1).map { value_Alignment($0, tokens) } ?? .center), { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view374(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).menuActionDismissBehavior((node.int(1).map { value_MenuActionDismissBehavior($0, tokens) } ?? value_MenuActionDismissBehavior(0, tokens))))
}

@MainActor @inline(never)
private func view375(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).menuIndicator((node.int(1).map { value_Visibility($0, tokens) } ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view376(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).menuOrder((node.int(1).map { value_MenuOrder($0, tokens) } ?? value_MenuOrder(0, tokens))))
}

@MainActor @inline(never)
private func view377(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).minimumScaleFactor((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view378(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).monospaced((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view379(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).monospacedDigit())
}

@MainActor @inline(never)
private func view380(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).moveDisabled((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view381(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).multilineTextAlignment((node.int(1).map { value_TextAlignment($0, tokens) } ?? value_TextAlignment(0, tokens))))
}

@MainActor @inline(never)
private func view382(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).navigationLinkIndicatorVisibility((node.int(1).map { value_Visibility($0, tokens) } ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view383(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).navigationSplitViewColumnWidth((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view384(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).navigationSplitViewColumnWidth(min: node.cgFloat(1), ideal: (node.cgFloat(2) ?? 0), max: node.cgFloat(3)))
}

@MainActor @inline(never)
private func view386(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).offset(x: (node.cgFloat(1) ?? 0), y: (node.cgFloat(2) ?? 0)))
}

@MainActor @inline(never)
private func view387(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).onAppear())
}

@MainActor @inline(never)
private func view388(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).onDisappear())
}

@MainActor @inline(never)
private func view389(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).opacity((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view391(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).overlay((node.int(1).map { value_ShapeStyleColor($0, tokens) } ?? value_ShapeStyleColor(0, tokens)), ignoresSafeAreaEdges: (node.int(2).map { value_Edge_Set($0, tokens) } ?? .all)))
}

@MainActor @inline(never)
private func view393(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).overlay(alignment: (node.int(1).map { value_Alignment($0, tokens) } ?? .center), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
}

@MainActor @inline(never)
private func view394(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).padding((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view396(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).padding((node.int(1).map { value_Edge_Set($0, tokens) } ?? .all), node.cgFloat(2)))
}

@MainActor @inline(never)
private func view397(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).paletteSelectionEffect((node.int(1).map { value_PaletteSelectionEffect($0, tokens) } ?? value_PaletteSelectionEffect(0, tokens))))
}

@MainActor @inline(never)
private func view399(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).position(x: (node.cgFloat(1) ?? 0), y: (node.cgFloat(2) ?? 0)))
}

@MainActor @inline(never)
private func view400(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).privacySensitive((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view401(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).redacted(reason: (node.int(1).map { value_RedactionReasons($0, tokens) } ?? value_RedactionReasons(0, tokens))))
}

@MainActor @inline(never)
private func view402(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).rotationEffect((node.int(1).map { value_Angle($0, tokens) } ?? value_Angle(0, tokens)), anchor: (node.int(2).map { value_UnitPoint($0, tokens) } ?? .center)))
}

@MainActor @inline(never)
private func view403(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).safeAreaInset(edge: (node.int(1).map { value_HorizontalEdge($0, tokens) } ?? value_HorizontalEdge(0, tokens)), alignment: (node.int(2).map { value_VerticalAlignment($0, tokens) } ?? .center), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view404(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).safeAreaInset(edge: (node.int(1).map { value_VerticalEdge($0, tokens) } ?? value_VerticalEdge(0, tokens)), alignment: (node.int(2).map { value_HorizontalAlignment($0, tokens) } ?? .center), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
}

@MainActor @inline(never)
private func view405(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).safeAreaPadding((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view407(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).safeAreaPadding((node.int(1).map { value_Edge_Set($0, tokens) } ?? .all), node.cgFloat(2)))
}

@MainActor @inline(never)
private func view408(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).saturation((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view409(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scaleEffect((node.cgFloat(1) ?? 0), anchor: (node.int(2).map { value_UnitPoint($0, tokens) } ?? .center)))
}

@MainActor @inline(never)
private func view411(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scaleEffect(x: (node.cgFloat(1) ?? 1.0), y: (node.cgFloat(2) ?? 1.0), anchor: (node.int(3).map { value_UnitPoint($0, tokens) } ?? .center)))
}

@MainActor @inline(never)
private func view412(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scaledToFill())
}

@MainActor @inline(never)
private func view413(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scaledToFit())
}

@MainActor @inline(never)
private func view414(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scenePadding((node.int(1).map { value_Edge_Set($0, tokens) } ?? .all)))
}

@MainActor @inline(never)
private func view415(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scenePadding((node.int(1).map { value_ScenePadding($0, tokens) } ?? value_ScenePadding(0, tokens)), edges: (node.int(2).map { value_Edge_Set($0, tokens) } ?? .all)))
}

@MainActor @inline(never)
private func view416(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollBounceBehavior((node.int(1).map { value_ScrollBounceBehavior($0, tokens) } ?? value_ScrollBounceBehavior(0, tokens)), axes: (node.int(2).map { value_Axis_Set($0, tokens) } ?? [.vertical])))
}

@MainActor @inline(never)
private func view417(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollClipDisabled((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view418(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollContentBackground((node.int(1).map { value_Visibility($0, tokens) } ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view419(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollDisabled((node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view420(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollDismissesKeyboard((node.int(1).map { value_ScrollDismissesKeyboardMode($0, tokens) } ?? value_ScrollDismissesKeyboardMode(0, tokens))))
}

@MainActor @inline(never)
private func view421(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollIndicators((node.int(1).map { value_ScrollIndicatorVisibility($0, tokens) } ?? value_ScrollIndicatorVisibility(0, tokens)), axes: (node.int(2).map { value_Axis_Set($0, tokens) } ?? [.vertical, .horizontal])))
}

@MainActor @inline(never)
private func view422(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollIndicatorsFlash(onAppear: (node.bool(1) ?? false)))
}

@MainActor @inline(never)
private func view424(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).scrollTargetLayout(isEnabled: (node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view425(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).searchCompletion((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view427(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).selectionDisabled((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view428(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).shadow(color: (node.int(1).map { value_Color($0, tokens) } ?? Color(.sRGBLinear, white: 0, opacity: 0.33)), radius: (node.cgFloat(2) ?? 0), x: (node.cgFloat(3) ?? 0), y: (node.cgFloat(4) ?? 0)))
}

@MainActor @inline(never)
private func view429(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).speechAdjustedPitch((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view430(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).speechAlwaysIncludesPunctuation((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view431(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).speechAnnouncementsQueued((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view432(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).speechSpellsOutCharacters((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view433(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).springLoadingBehavior((node.int(1).map { value_SpringLoadingBehavior($0, tokens) } ?? value_SpringLoadingBehavior(0, tokens))))
}

@MainActor @inline(never)
private func view434(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).strikethrough((node.bool(1) ?? true), pattern: (node.int(2).map { value_Text_LineStyle_Pattern($0, tokens) } ?? .solid), color: node.int(3).map { value_Color($0, tokens) }))
}

@MainActor @inline(never)
private func view435(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).submitLabel((node.int(1).map { value_SubmitLabel($0, tokens) } ?? value_SubmitLabel(0, tokens))))
}

@MainActor @inline(never)
private func view436(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).submitScope((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view437(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).swipeActions(edge: (node.int(1).map { value_HorizontalEdge($0, tokens) } ?? .trailing), allowsFullSwipe: (node.bool(2) ?? true), content: { ChildViews(nodes: node.views(3), tokens: tokens) }))
}

@MainActor @inline(never)
private func view438(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).symbolEffectsRemoved((node.bool(1) ?? true)))
}

@MainActor @inline(never)
private func view439(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).symbolRenderingMode(node.int(1).map { value_SymbolRenderingMode($0, tokens) }))
}

@MainActor @inline(never)
private func view440(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).symbolVariant((node.int(1).map { value_SymbolVariants($0, tokens) } ?? value_SymbolVariants(0, tokens))))
}

@MainActor @inline(never)
private func view441(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).tabItem({ ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view442(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).tableColumnHeaders((node.int(1).map { value_Visibility($0, tokens) } ?? value_Visibility(0, tokens))))
}

@MainActor @inline(never)
private func view443(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).textCase(node.int(1).map { value_Text_Case($0, tokens) }))
}

@MainActor @inline(never)
private func view444(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).textScale((node.int(1).map { value_Text_Scale($0, tokens) } ?? value_Text_Scale(0, tokens)), isEnabled: (node.bool(2) ?? true)))
}

@MainActor @inline(never)
private func view445(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).tint(node.int(1).map { value_Color($0, tokens) }))
}

@MainActor @inline(never)
private func view446(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).tint(node.int(1).map { value_ShapeStyleColor($0, tokens) }))
}

@MainActor @inline(never)
private func view447(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).tracking((node.cgFloat(1) ?? 0)))
}

@MainActor @inline(never)
private func view449(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).transition((node.int(1).map { value_AnyTransition($0, tokens) } ?? value_AnyTransition(0, tokens))))
}

@MainActor @inline(never)
private func view450(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).truncationMode((node.int(1).map { value_Text_TruncationMode($0, tokens) } ?? value_Text_TruncationMode(0, tokens))))
}

@MainActor @inline(never)
private func view451(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).typeSelectEquivalent((node.key(1) ?? LocalizedStringKey(""))))
}

@MainActor @inline(never)
private func view452(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).typeSelectEquivalent((node.string(1) ?? "")))
}

@MainActor @inline(never)
private func view456(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).typesettingLanguage((node.int(1).map { value_TypesettingLanguage($0, tokens) } ?? value_TypesettingLanguage(0, tokens)), isEnabled: (node.bool(2) ?? true)))
}

@MainActor @inline(never)
private func view457(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).underline((node.bool(1) ?? true), pattern: (node.int(2).map { value_Text_LineStyle_Pattern($0, tokens) } ?? .solid), color: node.int(3).map { value_Color($0, tokens) }))
}

@MainActor @inline(never)
private func view458(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).unredacted())
}

@MainActor @inline(never)
private func view459(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(renderView(node.view(0), tokens).zIndex((node.double(1) ?? 0)))
}

@MainActor @inline(never)
private func view460(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ViewThatFits(in: (node.int(0).map { value_Axis_Set($0, tokens) } ?? [.horizontal, .vertical]), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}

@MainActor @inline(never)
private func view461(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(ZStack(alignment: (node.int(0).map { value_Alignment($0, tokens) } ?? .center), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
}
