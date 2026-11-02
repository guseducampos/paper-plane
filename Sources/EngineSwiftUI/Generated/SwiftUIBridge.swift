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
func value_SubmitTriggers(_ id: Int, _ tokens: RenderContext) -> SubmitTriggers {
    switch id {
    case 1: return SubmitTriggers.text
    default: return SubmitTriggers.search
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
    case 141: return renderText(node.view(0), tokens).accessibilityHeading((node.int(1).map { value_AccessibilityHeadingLevel($0, tokens) } ?? value_AccessibilityHeadingLevel(0, tokens)))
    case 142: return renderText(node.view(0), tokens).accessibilityLabel((node.key(1) ?? LocalizedStringKey("")))
    case 143: return renderText(node.view(0), tokens).accessibilityLabel((node.string(1) ?? ""))
    case 145: return renderText(node.view(0), tokens).accessibilityTextContentType((node.int(1).map { value_AccessibilityTextContentType($0, tokens) } ?? value_AccessibilityTextContentType(0, tokens)))
    case 146: return renderText(node.view(0), tokens).baselineOffset((node.cgFloat(1) ?? 0))
    case 147: return renderText(node.view(0), tokens).bold()
    case 148: return renderText(node.view(0), tokens).bold((node.bool(1) ?? false))
    case 149: return renderText(node.view(0), tokens).font(node.int(1).map { value_Font($0, tokens) })
    case 150: return renderText(node.view(0), tokens).fontDesign(node.int(1).map { value_Font_Design($0, tokens) })
    case 151: return renderText(node.view(0), tokens).fontWeight(node.int(1).map { value_Font_Weight($0, tokens) })
    case 152: return renderText(node.view(0), tokens).fontWidth(node.int(1).map { value_Font_Width($0, tokens) })
    case 153: return renderText(node.view(0), tokens).foregroundColor(node.int(1).map { value_Color($0, tokens) })
    case 154: return renderText(node.view(0), tokens).foregroundStyle((node.int(1).map { value_ShapeStyleColor($0, tokens) } ?? value_ShapeStyleColor(0, tokens)))
    case 155: return Text((node.key(0) ?? LocalizedStringKey("")), tableName: node.string(1))
    case 156: return Text((node.string(0) ?? ""))
    case 162: return Text(verbatim: (node.string(0) ?? ""))
    case 163: return renderText(node.view(0), tokens).italic()
    case 164: return renderText(node.view(0), tokens).italic((node.bool(1) ?? false))
    case 165: return renderText(node.view(0), tokens).kerning((node.cgFloat(1) ?? 0))
    case 166: return renderText(node.view(0), tokens).monospaced((node.bool(1) ?? true))
    case 167: return renderText(node.view(0), tokens).monospacedDigit()
    case 168: return renderText(node.view(0), tokens).speechAdjustedPitch((node.double(1) ?? 0))
    case 169: return renderText(node.view(0), tokens).speechAlwaysIncludesPunctuation((node.bool(1) ?? true))
    case 170: return renderText(node.view(0), tokens).speechAnnouncementsQueued((node.bool(1) ?? true))
    case 171: return renderText(node.view(0), tokens).speechSpellsOutCharacters((node.bool(1) ?? true))
    case 172: return renderText(node.view(0), tokens).strikethrough((node.bool(1) ?? true), color: node.int(2).map { value_Color($0, tokens) })
    case 173: return renderText(node.view(0), tokens).strikethrough((node.bool(1) ?? true), pattern: (node.int(2).map { value_Text_LineStyle_Pattern($0, tokens) } ?? value_Text_LineStyle_Pattern(0, tokens)), color: node.int(3).map { value_Color($0, tokens) })
    case 174: return renderText(node.view(0), tokens).textScale((node.int(1).map { value_Text_Scale($0, tokens) } ?? value_Text_Scale(0, tokens)), isEnabled: (node.bool(2) ?? true))
    case 175: return renderText(node.view(0), tokens).tracking((node.cgFloat(1) ?? 0))
    case 177: return renderText(node.view(0), tokens).typesettingLanguage((node.int(1).map { value_TypesettingLanguage($0, tokens) } ?? value_TypesettingLanguage(0, tokens)), isEnabled: (node.bool(2) ?? true))
    case 178: return renderText(node.view(0), tokens).underline((node.bool(1) ?? true), color: node.int(2).map { value_Color($0, tokens) })
    case 179: return renderText(node.view(0), tokens).underline((node.bool(1) ?? true), pattern: (node.int(2).map { value_Text_LineStyle_Pattern($0, tokens) } ?? value_Text_LineStyle_Pattern(0, tokens)), color: node.int(3).map { value_Color($0, tokens) })
    default: return Text(verbatim: "")
    }
}

@MainActor
func renderView(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    switch node.api {
    case 0: return AnyView(Button((node.key(0) ?? LocalizedStringKey("")), action: { tokens.perform(node.action(1)) }))
    case 3: return AnyView(Button((node.key(0) ?? LocalizedStringKey("")), role: node.int(1).map { value_ButtonRole($0, tokens) }, action: { tokens.perform(node.action(2)) }))
    case 6: return AnyView(Button((node.string(0) ?? ""), action: { tokens.perform(node.action(1)) }))
    case 9: return AnyView(Button((node.string(0) ?? ""), role: node.int(1).map { value_ButtonRole($0, tokens) }, action: { tokens.perform(node.action(2)) }))
    case 19: return AnyView(Button(action: { tokens.perform(node.action(0)) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
    case 20: return AnyView(Button(role: node.int(0).map { value_ButtonRole($0, tokens) }, action: { tokens.perform(node.action(1)) }, label: { ChildViews(nodes: node.views(2), tokens: tokens) }))
    case 21: return AnyView(Color((node.string(0) ?? "")))
    case 23: return AnyView(Color((node.int(0).map { value_Color_RGBColorSpace($0, tokens) } ?? .sRGB), red: (node.double(1) ?? 0), green: (node.double(2) ?? 0), blue: (node.double(3) ?? 0), opacity: (node.double(4) ?? 1)))
    case 24: return AnyView(Color((node.int(0).map { value_Color_RGBColorSpace($0, tokens) } ?? .sRGB), white: (node.double(1) ?? 0), opacity: (node.double(2) ?? 1)))
    case 25: return AnyView(Color((node.int(0).map { value_ShapeStyleColor($0, tokens) } ?? value_ShapeStyleColor(0, tokens))))
    case 27: return AnyView(Color(hue: (node.double(0) ?? 0), saturation: (node.double(1) ?? 0), brightness: (node.double(2) ?? 0), opacity: (node.double(3) ?? 1)))
    case 29: return AnyView(ControlGroup((node.key(0) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
    case 31: return AnyView(ControlGroup((node.key(0) ?? LocalizedStringKey("")), systemImage: (node.string(1) ?? ""), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
    case 32: return AnyView(ControlGroup((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
    case 34: return AnyView(ControlGroup((node.string(0) ?? ""), systemImage: (node.string(1) ?? ""), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
    case 39: return AnyView(ControlGroup(content: { ChildViews(nodes: node.views(0), tokens: tokens) }))
    case 40: return AnyView(ControlGroup(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
    case 41: return AnyView(DisclosureGroup((node.key(0) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
    case 43: return AnyView(DisclosureGroup((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
    case 47: return AnyView(DisclosureGroup(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
    case 49: return AnyView(Divider())
    case 50: return AnyView(EmptyView())
    case 52: return AnyView(Form(content: { ChildViews(nodes: node.views(0), tokens: tokens) }))
    case 53: return AnyView(Grid(alignment: (node.int(0).map { value_Alignment($0, tokens) } ?? .center), horizontalSpacing: node.cgFloat(1), verticalSpacing: node.cgFloat(2), content: { ChildViews(nodes: node.views(3), tokens: tokens) }))
    case 54: return AnyView(GridRow(alignment: node.int(0).map { value_VerticalAlignment($0, tokens) }, content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
    case 55: return AnyView(GroupBox((node.key(0) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
    case 56: return AnyView(GroupBox((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
    case 60: return AnyView(GroupBox(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
    case 62: return AnyView(HStack(alignment: (node.int(0).map { value_VerticalAlignment($0, tokens) } ?? .center), spacing: node.cgFloat(1), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
    case 63: return AnyView(HelpLink(action: { tokens.perform(node.action(0)) }))
    case 67: return AnyView(Image((node.string(0) ?? "")))
    case 69: return AnyView(Image((node.string(0) ?? ""), variableValue: node.double(1)))
    case 75: return AnyView(Image(decorative: (node.string(0) ?? "")))
    case 76: return AnyView(Image(decorative: (node.string(0) ?? ""), variableValue: node.double(1)))
    case 80: return AnyView(Image(systemName: (node.string(0) ?? "")))
    case 81: return AnyView(Image(systemName: (node.string(0) ?? ""), variableValue: node.double(1)))
    case 92: return AnyView(Label(title: { ChildViews(nodes: node.views(0), tokens: tokens) }, icon: { ChildViews(nodes: node.views(1), tokens: tokens) }))
    case 93: return AnyView(LabeledContent((node.key(0) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
    case 96: return AnyView(LabeledContent((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
    case 100: return AnyView(LabeledContent(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
    case 101: return AnyView(LazyHStack(alignment: (node.int(0).map { value_VerticalAlignment($0, tokens) } ?? .center), spacing: node.cgFloat(1), pinnedViews: (node.int(2).map { value_PinnedScrollableViews($0, tokens) } ?? .init()), content: { ChildViews(nodes: node.views(3), tokens: tokens) }))
    case 102: return AnyView(LazyVStack(alignment: (node.int(0).map { value_HorizontalAlignment($0, tokens) } ?? .center), spacing: node.cgFloat(1), pinnedViews: (node.int(2).map { value_PinnedScrollableViews($0, tokens) } ?? .init()), content: { ChildViews(nodes: node.views(3), tokens: tokens) }))
    case 103: return AnyView(Menu((node.key(0) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
    case 104: return AnyView(Menu((node.key(0) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }, primaryAction: { tokens.perform(node.action(2)) }))
    case 109: return AnyView(Menu((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
    case 110: return AnyView(Menu((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }, primaryAction: { tokens.perform(node.action(2)) }))
    case 120: return AnyView(Menu(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
    case 121: return AnyView(Menu(content: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }, primaryAction: { tokens.perform(node.action(2)) }))
    case 122: return AnyView(MenuButton((node.key(0) ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
    case 123: return AnyView(MenuButton((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
    case 126: return AnyView(NavigationLink((node.key(0) ?? LocalizedStringKey("")), destination: { ChildViews(nodes: node.views(1), tokens: tokens) }))
    case 129: return AnyView(NavigationLink((node.string(0) ?? ""), destination: { ChildViews(nodes: node.views(1), tokens: tokens) }))
    case 134: return AnyView(NavigationLink(destination: { ChildViews(nodes: node.views(0), tokens: tokens) }, label: { ChildViews(nodes: node.views(1), tokens: tokens) }))
    case 137: return AnyView(NavigationStack(root: { ChildViews(nodes: node.views(0), tokens: tokens) }))
    case 138: return AnyView(ScrollView((node.int(0).map { value_Axis_Set($0, tokens) } ?? .vertical), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
    case 139: return AnyView(ScrollView((node.int(0).map { value_Axis_Set($0, tokens) } ?? .vertical), showsIndicators: (node.bool(1) ?? true), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
    case 140: return AnyView(Spacer(minLength: node.cgFloat(0)))
    case 180: return AnyView(VStack(alignment: (node.int(0).map { value_HorizontalAlignment($0, tokens) } ?? .center), spacing: node.cgFloat(1), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
    case 181: return AnyView(renderView(node.view(0), tokens).accentColor(node.int(1).map { value_Color($0, tokens) }))
    case 182: return AnyView(renderView(node.view(0), tokens).accessibilityAction(action: { tokens.perform(node.action(1)) }, label: { ChildViews(nodes: node.views(2), tokens: tokens) }))
    case 183: return AnyView(renderView(node.view(0), tokens).accessibilityActions({ ChildViews(nodes: node.views(1), tokens: tokens) }))
    case 184: return AnyView(renderView(node.view(0), tokens).accessibilityChildren(children: { ChildViews(nodes: node.views(1), tokens: tokens) }))
    case 185: return AnyView(renderView(node.view(0), tokens).accessibilityElement(children: (node.int(1).map { value_AccessibilityChildBehavior($0, tokens) } ?? .ignore)))
    case 186: return AnyView(renderView(node.view(0), tokens).accessibilityIgnoresInvertColors((node.bool(1) ?? true)))
    case 187: return AnyView(renderView(node.view(0), tokens).accessibilityRepresentation(representation: { ChildViews(nodes: node.views(1), tokens: tokens) }))
    case 188: return AnyView(renderView(node.view(0), tokens).accessibilityShowsLargeContentViewer())
    case 189: return AnyView(renderView(node.view(0), tokens).accessibilityShowsLargeContentViewer({ ChildViews(nodes: node.views(1), tokens: tokens) }))
    case 190: return AnyView(renderView(node.view(0), tokens).allowedDynamicRange(node.int(1).map { value_Image_DynamicRange($0, tokens) }))
    case 191: return AnyView(renderView(node.view(0), tokens).allowsHitTesting((node.bool(1) ?? false)))
    case 192: return AnyView(renderView(node.view(0), tokens).allowsTightening((node.bool(1) ?? false)))
    case 193: return AnyView(renderView(node.view(0), tokens).alternatingRowBackgrounds((node.int(1).map { value_AlternatingRowBackgroundBehavior($0, tokens) } ?? .enabled)))
    case 194: return AnyView(renderView(node.view(0), tokens).animation(node.int(1).map { value_Animation($0, tokens) }))
    case 197: return AnyView(renderView(node.view(0), tokens).aspectRatio(node.cgFloat(1), contentMode: (node.int(2).map { value_ContentMode($0, tokens) } ?? value_ContentMode(0, tokens))))
    case 199: return AnyView(renderView(node.view(0), tokens).autocorrectionDisabled((node.bool(1) ?? true)))
    case 201: return AnyView(renderView(node.view(0), tokens).background((node.int(1).map { value_ShapeStyleColor($0, tokens) } ?? value_ShapeStyleColor(0, tokens)), ignoresSafeAreaEdges: (node.int(2).map { value_Edge_Set($0, tokens) } ?? .all)))
    case 203: return AnyView(renderView(node.view(0), tokens).background(alignment: (node.int(1).map { value_Alignment($0, tokens) } ?? .center), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
    case 204: return AnyView(renderView(node.view(0), tokens).background(ignoresSafeAreaEdges: (node.int(1).map { value_Edge_Set($0, tokens) } ?? .all)))
    case 206: return AnyView(renderView(node.view(0), tokens).backgroundStyle((node.int(1).map { value_ShapeStyleColor($0, tokens) } ?? value_ShapeStyleColor(0, tokens))))
    case 207: return AnyView(renderView(node.view(0), tokens).badge((node.int(1) ?? 0)))
    case 208: return AnyView(renderView(node.view(0), tokens).badge(node.key(1)))
    case 209: return AnyView(renderView(node.view(0), tokens).badge(node.string(1)))
    case 211: return AnyView(renderView(node.view(0), tokens).badgeProminence((node.int(1).map { value_BadgeProminence($0, tokens) } ?? value_BadgeProminence(0, tokens))))
    case 212: return AnyView(renderView(node.view(0), tokens).baselineOffset((node.cgFloat(1) ?? 0)))
    case 213: return AnyView(renderView(node.view(0), tokens).blendMode((node.int(1).map { value_BlendMode($0, tokens) } ?? value_BlendMode(0, tokens))))
    case 214: return AnyView(renderView(node.view(0), tokens).blur(radius: (node.cgFloat(1) ?? 0), opaque: (node.bool(2) ?? false)))
    case 215: return AnyView(renderView(node.view(0), tokens).bold((node.bool(1) ?? true)))
    case 216: return AnyView(renderView(node.view(0), tokens).border((node.int(1).map { value_ShapeStyleColor($0, tokens) } ?? value_ShapeStyleColor(0, tokens)), width: (node.cgFloat(2) ?? 1)))
    case 217: return AnyView(renderView(node.view(0), tokens).brightness((node.double(1) ?? 0)))
    case 218: return AnyView(renderView(node.view(0), tokens).buttonBorderShape((node.int(1).map { value_ButtonBorderShape($0, tokens) } ?? value_ButtonBorderShape(0, tokens))))
    case 219: return AnyView(renderView(node.view(0), tokens).buttonRepeatBehavior((node.int(1).map { value_ButtonRepeatBehavior($0, tokens) } ?? value_ButtonRepeatBehavior(0, tokens))))
    case 220: return AnyView(renderView(node.view(0), tokens).clipped(antialiased: (node.bool(1) ?? false)))
    case 221: return AnyView(renderView(node.view(0), tokens).colorInvert())
    case 222: return AnyView(renderView(node.view(0), tokens).colorMultiply((node.int(1).map { value_Color($0, tokens) } ?? value_Color(0, tokens))))
    case 223: return AnyView(renderView(node.view(0), tokens).colorScheme((node.int(1).map { value_ColorScheme($0, tokens) } ?? value_ColorScheme(0, tokens))))
    case 224: return AnyView(renderView(node.view(0), tokens).compositingGroup())
    case 225: return AnyView(renderView(node.view(0), tokens).contentMargins((node.cgFloat(1) ?? 0), for: (node.int(2).map { value_ContentMarginPlacement($0, tokens) } ?? .automatic)))
    case 226: return AnyView(renderView(node.view(0), tokens).contentMargins((node.int(1).map { value_Edge_Set($0, tokens) } ?? .all), node.cgFloat(2), for: (node.int(3).map { value_ContentMarginPlacement($0, tokens) } ?? .automatic)))
    case 228: return AnyView(renderView(node.view(0), tokens).contentTransition((node.int(1).map { value_ContentTransition($0, tokens) } ?? value_ContentTransition(0, tokens))))
    case 231: return AnyView(renderView(node.view(0), tokens).contextMenu(menuItems: { ChildViews(nodes: node.views(1), tokens: tokens) }))
    case 232: return AnyView(renderView(node.view(0), tokens).contextMenu(menuItems: { ChildViews(nodes: node.views(1), tokens: tokens) }, preview: { ChildViews(nodes: node.views(2), tokens: tokens) }))
    case 233: return AnyView(renderView(node.view(0), tokens).contrast((node.double(1) ?? 0)))
    case 234: return AnyView(renderView(node.view(0), tokens).controlSize((node.int(1).map { value_ControlSize($0, tokens) } ?? value_ControlSize(0, tokens))))
    case 235: return AnyView(renderView(node.view(0), tokens).cornerRadius((node.cgFloat(1) ?? 0), antialiased: (node.bool(2) ?? true)))
    case 236: return AnyView(renderView(node.view(0), tokens).defaultScrollAnchor(node.int(1).map { value_UnitPoint($0, tokens) }))
    case 237: return AnyView(renderView(node.view(0), tokens).deleteDisabled((node.bool(1) ?? false)))
    case 238: return AnyView(renderView(node.view(0), tokens).dialogSeverity((node.int(1).map { value_DialogSeverity($0, tokens) } ?? value_DialogSeverity(0, tokens))))
    case 239: return AnyView(renderView(node.view(0), tokens).disableAutocorrection(node.bool(1)))
    case 240: return AnyView(renderView(node.view(0), tokens).disabled((node.bool(1) ?? false)))
    case 241: return AnyView(renderView(node.view(0), tokens).drawingGroup(opaque: (node.bool(1) ?? false), colorMode: (node.int(2).map { value_ColorRenderingMode($0, tokens) } ?? .nonLinear)))
    case 243: return AnyView(renderView(node.view(0), tokens).dynamicTypeSize((node.int(1).map { value_DynamicTypeSize($0, tokens) } ?? value_DynamicTypeSize(0, tokens))))
    case 244: return AnyView(renderView(node.view(0), tokens).edgesIgnoringSafeArea((node.int(1).map { value_Edge_Set($0, tokens) } ?? value_Edge_Set(0, tokens))))
    case 245: return AnyView(renderView(node.view(0), tokens).fileDialogBrowserOptions((node.int(1).map { value_FileDialogBrowserOptions($0, tokens) } ?? value_FileDialogBrowserOptions(0, tokens))))
    case 246: return AnyView(renderView(node.view(0), tokens).fileDialogConfirmationLabel((node.key(1) ?? LocalizedStringKey(""))))
    case 247: return AnyView(renderView(node.view(0), tokens).fileDialogConfirmationLabel((node.string(1) ?? "")))
    case 250: return AnyView(renderView(node.view(0), tokens).fileDialogCustomizationID((node.string(1) ?? "")))
    case 251: return AnyView(renderView(node.view(0), tokens).fileDialogImportsUnresolvedAliases((node.bool(1) ?? false)))
    case 252: return AnyView(renderView(node.view(0), tokens).fileDialogMessage((node.key(1) ?? LocalizedStringKey(""))))
    case 253: return AnyView(renderView(node.view(0), tokens).fileDialogMessage((node.string(1) ?? "")))
    case 256: return AnyView(renderView(node.view(0), tokens).fileExporterFilenameLabel((node.key(1) ?? LocalizedStringKey(""))))
    case 257: return AnyView(renderView(node.view(0), tokens).fileExporterFilenameLabel((node.string(1) ?? "")))
    case 260: return AnyView(renderView(node.view(0), tokens).fixedSize())
    case 261: return AnyView(renderView(node.view(0), tokens).fixedSize(horizontal: (node.bool(1) ?? false), vertical: (node.bool(2) ?? false)))
    case 262: return AnyView(renderView(node.view(0), tokens).flipsForRightToLeftLayoutDirection((node.bool(1) ?? false)))
    case 263: return AnyView(renderView(node.view(0), tokens).focusEffectDisabled((node.bool(1) ?? true)))
    case 264: return AnyView(renderView(node.view(0), tokens).focusSection())
    case 265: return AnyView(renderView(node.view(0), tokens).focusable((node.bool(1) ?? true)))
    case 266: return AnyView(renderView(node.view(0), tokens).focusable((node.bool(1) ?? true), interactions: (node.int(2).map { value_FocusInteractions($0, tokens) } ?? value_FocusInteractions(0, tokens))))
    case 267: return AnyView(renderView(node.view(0), tokens).font(node.int(1).map { value_Font($0, tokens) }))
    case 268: return AnyView(renderView(node.view(0), tokens).fontDesign(node.int(1).map { value_Font_Design($0, tokens) }))
    case 269: return AnyView(renderView(node.view(0), tokens).fontWeight(node.int(1).map { value_Font_Weight($0, tokens) }))
    case 270: return AnyView(renderView(node.view(0), tokens).fontWidth(node.int(1).map { value_Font_Width($0, tokens) }))
    case 271: return AnyView(renderView(node.view(0), tokens).foregroundColor(node.int(1).map { value_Color($0, tokens) }))
    case 272: return AnyView(renderView(node.view(0), tokens).foregroundStyle((node.int(1).map { value_ShapeStyleColor($0, tokens) } ?? value_ShapeStyleColor(0, tokens))))
    case 273: return AnyView(renderView(node.view(0), tokens).foregroundStyle((node.int(1).map { value_ShapeStyleColor($0, tokens) } ?? value_ShapeStyleColor(0, tokens)), (node.int(2).map { value_ShapeStyleColor($0, tokens) } ?? value_ShapeStyleColor(0, tokens))))
    case 274: return AnyView(renderView(node.view(0), tokens).foregroundStyle((node.int(1).map { value_ShapeStyleColor($0, tokens) } ?? value_ShapeStyleColor(0, tokens)), (node.int(2).map { value_ShapeStyleColor($0, tokens) } ?? value_ShapeStyleColor(0, tokens)), (node.int(3).map { value_ShapeStyleColor($0, tokens) } ?? value_ShapeStyleColor(0, tokens))))
    case 275: return AnyView(renderView(node.view(0), tokens).frame(minWidth: node.cgFloat(1), idealWidth: node.cgFloat(2), maxWidth: node.cgFloat(3), minHeight: node.cgFloat(4), idealHeight: node.cgFloat(5), maxHeight: node.cgFloat(6), alignment: (node.int(7).map { value_Alignment($0, tokens) } ?? .center)))
    case 276: return AnyView(renderView(node.view(0), tokens).frame(width: node.cgFloat(1), height: node.cgFloat(2), alignment: (node.int(3).map { value_Alignment($0, tokens) } ?? .center)))
    case 277: return AnyView(renderView(node.view(0), tokens).geometryGroup())
    case 278: return AnyView(renderView(node.view(0), tokens).grayscale((node.double(1) ?? 0)))
    case 279: return AnyView(renderView(node.view(0), tokens).gridCellAnchor((node.int(1).map { value_UnitPoint($0, tokens) } ?? value_UnitPoint(0, tokens))))
    case 280: return AnyView(renderView(node.view(0), tokens).gridCellUnsizedAxes((node.int(1).map { value_Axis_Set($0, tokens) } ?? value_Axis_Set(0, tokens))))
    case 281: return AnyView(renderView(node.view(0), tokens).gridColumnAlignment((node.int(1).map { value_HorizontalAlignment($0, tokens) } ?? value_HorizontalAlignment(0, tokens))))
    case 282: return AnyView(renderView(node.view(0), tokens).headerProminence((node.int(1).map { value_Prominence($0, tokens) } ?? value_Prominence(0, tokens))))
    case 283: return AnyView(renderView(node.view(0), tokens).help((node.key(1) ?? LocalizedStringKey(""))))
    case 284: return AnyView(renderView(node.view(0), tokens).help((node.string(1) ?? "")))
    case 286: return AnyView(renderView(node.view(0), tokens).hidden())
    case 287: return AnyView(renderView(node.view(0), tokens).horizontalRadioGroupLayout())
    case 288: return AnyView(renderView(node.view(0), tokens).hueRotation((node.int(1).map { value_Angle($0, tokens) } ?? value_Angle(0, tokens))))
    case 289: return AnyView(renderView(node.view(0), tokens).ignoresSafeArea((node.int(1).map { value_SafeAreaRegions($0, tokens) } ?? .all), edges: (node.int(2).map { value_Edge_Set($0, tokens) } ?? .all)))
    case 290: return AnyView(renderView(node.view(0), tokens).imageScale((node.int(1).map { value_Image_Scale($0, tokens) } ?? value_Image_Scale(0, tokens))))
    case 291: return AnyView(renderView(node.view(0), tokens).inspectorColumnWidth((node.cgFloat(1) ?? 0)))
    case 292: return AnyView(renderView(node.view(0), tokens).inspectorColumnWidth(min: node.cgFloat(1), ideal: (node.cgFloat(2) ?? 0), max: node.cgFloat(3)))
    case 293: return AnyView(renderView(node.view(0), tokens).interactionActivityTrackingTag((node.string(1) ?? "")))
    case 294: return AnyView(renderView(node.view(0), tokens).invalidatableContent((node.bool(1) ?? true)))
    case 295: return AnyView(renderView(node.view(0), tokens).italic((node.bool(1) ?? true)))
    case 296: return AnyView(renderView(node.view(0), tokens).kerning((node.cgFloat(1) ?? 0)))
    case 297: return AnyView(renderView(node.view(0), tokens).labelsHidden())
    case 298: return AnyView(renderView(node.view(0), tokens).layoutDirectionBehavior((node.int(1).map { value_LayoutDirectionBehavior($0, tokens) } ?? value_LayoutDirectionBehavior(0, tokens))))
    case 299: return AnyView(renderView(node.view(0), tokens).layoutPriority((node.double(1) ?? 0)))
    case 300: return AnyView(renderView(node.view(0), tokens).lineLimit((node.int(1) ?? 0), reservesSpace: (node.bool(2) ?? false)))
    case 301: return AnyView(renderView(node.view(0), tokens).lineLimit(node.int(1)))
    case 303: return AnyView(renderView(node.view(0), tokens).lineSpacing((node.cgFloat(1) ?? 0)))
    case 304: return AnyView(renderView(node.view(0), tokens).listItemTint(node.int(1).map { value_Color($0, tokens) }))
    case 305: return AnyView(renderView(node.view(0), tokens).listItemTint(node.int(1).map { value_ListItemTint($0, tokens) }))
    case 306: return AnyView(renderView(node.view(0), tokens).listRowSeparator((node.int(1).map { value_Visibility($0, tokens) } ?? value_Visibility(0, tokens)), edges: (node.int(2).map { value_VerticalEdge_Set($0, tokens) } ?? .all)))
    case 307: return AnyView(renderView(node.view(0), tokens).listRowSeparatorTint(node.int(1).map { value_Color($0, tokens) }, edges: (node.int(2).map { value_VerticalEdge_Set($0, tokens) } ?? .all)))
    case 308: return AnyView(renderView(node.view(0), tokens).listSectionSeparator((node.int(1).map { value_Visibility($0, tokens) } ?? value_Visibility(0, tokens)), edges: (node.int(2).map { value_VerticalEdge_Set($0, tokens) } ?? .all)))
    case 309: return AnyView(renderView(node.view(0), tokens).listSectionSeparatorTint(node.int(1).map { value_Color($0, tokens) }, edges: (node.int(2).map { value_VerticalEdge_Set($0, tokens) } ?? .all)))
    case 310: return AnyView(renderView(node.view(0), tokens).luminanceToAlpha())
    case 312: return AnyView(renderView(node.view(0), tokens).mask(alignment: (node.int(1).map { value_Alignment($0, tokens) } ?? .center), { ChildViews(nodes: node.views(2), tokens: tokens) }))
    case 313: return AnyView(renderView(node.view(0), tokens).menuActionDismissBehavior((node.int(1).map { value_MenuActionDismissBehavior($0, tokens) } ?? value_MenuActionDismissBehavior(0, tokens))))
    case 314: return AnyView(renderView(node.view(0), tokens).menuIndicator((node.int(1).map { value_Visibility($0, tokens) } ?? value_Visibility(0, tokens))))
    case 315: return AnyView(renderView(node.view(0), tokens).menuOrder((node.int(1).map { value_MenuOrder($0, tokens) } ?? value_MenuOrder(0, tokens))))
    case 316: return AnyView(renderView(node.view(0), tokens).minimumScaleFactor((node.cgFloat(1) ?? 0)))
    case 317: return AnyView(renderView(node.view(0), tokens).monospaced((node.bool(1) ?? true)))
    case 318: return AnyView(renderView(node.view(0), tokens).monospacedDigit())
    case 319: return AnyView(renderView(node.view(0), tokens).moveDisabled((node.bool(1) ?? false)))
    case 320: return AnyView(renderView(node.view(0), tokens).multilineTextAlignment((node.int(1).map { value_TextAlignment($0, tokens) } ?? value_TextAlignment(0, tokens))))
    case 321: return AnyView(renderView(node.view(0), tokens).navigationLinkIndicatorVisibility((node.int(1).map { value_Visibility($0, tokens) } ?? value_Visibility(0, tokens))))
    case 322: return AnyView(renderView(node.view(0), tokens).navigationSplitViewColumnWidth((node.cgFloat(1) ?? 0)))
    case 323: return AnyView(renderView(node.view(0), tokens).navigationSplitViewColumnWidth(min: node.cgFloat(1), ideal: (node.cgFloat(2) ?? 0), max: node.cgFloat(3)))
    case 325: return AnyView(renderView(node.view(0), tokens).offset(x: (node.cgFloat(1) ?? 0), y: (node.cgFloat(2) ?? 0)))
    case 326: return AnyView(renderView(node.view(0), tokens).onAppear())
    case 327: return AnyView(renderView(node.view(0), tokens).onDisappear())
    case 328: return AnyView(renderView(node.view(0), tokens).onLongPressGesture(minimumDuration: (node.double(1) ?? 0.5), maximumDistance: (node.cgFloat(2) ?? 10), perform: { tokens.perform(node.action(3)) }))
    case 329: return AnyView(renderView(node.view(0), tokens).onLongPressGesture(minimumDuration: (node.double(1) ?? 0.5), maximumDistance: (node.cgFloat(2) ?? 10), perform: { tokens.perform(node.action(4)) }))
    case 330: return AnyView(renderView(node.view(0), tokens).onSubmit(of: (node.int(1).map { value_SubmitTriggers($0, tokens) } ?? .text), { tokens.perform(node.action(2)) }))
    case 333: return AnyView(renderView(node.view(0), tokens).onTapGesture(count: (node.int(1) ?? 1), perform: { tokens.perform(node.action(2)) }))
    case 334: return AnyView(renderView(node.view(0), tokens).opacity((node.double(1) ?? 0)))
    case 336: return AnyView(renderView(node.view(0), tokens).overlay((node.int(1).map { value_ShapeStyleColor($0, tokens) } ?? value_ShapeStyleColor(0, tokens)), ignoresSafeAreaEdges: (node.int(2).map { value_Edge_Set($0, tokens) } ?? .all)))
    case 338: return AnyView(renderView(node.view(0), tokens).overlay(alignment: (node.int(1).map { value_Alignment($0, tokens) } ?? .center), content: { ChildViews(nodes: node.views(2), tokens: tokens) }))
    case 339: return AnyView(renderView(node.view(0), tokens).padding((node.cgFloat(1) ?? 0)))
    case 341: return AnyView(renderView(node.view(0), tokens).padding((node.int(1).map { value_Edge_Set($0, tokens) } ?? .all), node.cgFloat(2)))
    case 342: return AnyView(renderView(node.view(0), tokens).paletteSelectionEffect((node.int(1).map { value_PaletteSelectionEffect($0, tokens) } ?? value_PaletteSelectionEffect(0, tokens))))
    case 344: return AnyView(renderView(node.view(0), tokens).position(x: (node.cgFloat(1) ?? 0), y: (node.cgFloat(2) ?? 0)))
    case 345: return AnyView(renderView(node.view(0), tokens).privacySensitive((node.bool(1) ?? true)))
    case 346: return AnyView(renderView(node.view(0), tokens).redacted(reason: (node.int(1).map { value_RedactionReasons($0, tokens) } ?? value_RedactionReasons(0, tokens))))
    case 347: return AnyView(renderView(node.view(0), tokens).renameAction({ tokens.perform(node.action(1)) }))
    case 349: return AnyView(renderView(node.view(0), tokens).rotationEffect((node.int(1).map { value_Angle($0, tokens) } ?? value_Angle(0, tokens)), anchor: (node.int(2).map { value_UnitPoint($0, tokens) } ?? .center)))
    case 350: return AnyView(renderView(node.view(0), tokens).safeAreaInset(edge: (node.int(1).map { value_HorizontalEdge($0, tokens) } ?? value_HorizontalEdge(0, tokens)), alignment: (node.int(2).map { value_VerticalAlignment($0, tokens) } ?? .center), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
    case 351: return AnyView(renderView(node.view(0), tokens).safeAreaInset(edge: (node.int(1).map { value_VerticalEdge($0, tokens) } ?? value_VerticalEdge(0, tokens)), alignment: (node.int(2).map { value_HorizontalAlignment($0, tokens) } ?? .center), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4), tokens: tokens) }))
    case 352: return AnyView(renderView(node.view(0), tokens).safeAreaPadding((node.cgFloat(1) ?? 0)))
    case 354: return AnyView(renderView(node.view(0), tokens).safeAreaPadding((node.int(1).map { value_Edge_Set($0, tokens) } ?? .all), node.cgFloat(2)))
    case 355: return AnyView(renderView(node.view(0), tokens).saturation((node.double(1) ?? 0)))
    case 356: return AnyView(renderView(node.view(0), tokens).scaleEffect((node.cgFloat(1) ?? 0), anchor: (node.int(2).map { value_UnitPoint($0, tokens) } ?? .center)))
    case 358: return AnyView(renderView(node.view(0), tokens).scaleEffect(x: (node.cgFloat(1) ?? 1.0), y: (node.cgFloat(2) ?? 1.0), anchor: (node.int(3).map { value_UnitPoint($0, tokens) } ?? .center)))
    case 359: return AnyView(renderView(node.view(0), tokens).scaledToFill())
    case 360: return AnyView(renderView(node.view(0), tokens).scaledToFit())
    case 361: return AnyView(renderView(node.view(0), tokens).scenePadding((node.int(1).map { value_Edge_Set($0, tokens) } ?? .all)))
    case 362: return AnyView(renderView(node.view(0), tokens).scenePadding((node.int(1).map { value_ScenePadding($0, tokens) } ?? value_ScenePadding(0, tokens)), edges: (node.int(2).map { value_Edge_Set($0, tokens) } ?? .all)))
    case 363: return AnyView(renderView(node.view(0), tokens).scrollBounceBehavior((node.int(1).map { value_ScrollBounceBehavior($0, tokens) } ?? value_ScrollBounceBehavior(0, tokens)), axes: (node.int(2).map { value_Axis_Set($0, tokens) } ?? [.vertical])))
    case 364: return AnyView(renderView(node.view(0), tokens).scrollClipDisabled((node.bool(1) ?? true)))
    case 365: return AnyView(renderView(node.view(0), tokens).scrollContentBackground((node.int(1).map { value_Visibility($0, tokens) } ?? value_Visibility(0, tokens))))
    case 366: return AnyView(renderView(node.view(0), tokens).scrollDisabled((node.bool(1) ?? false)))
    case 367: return AnyView(renderView(node.view(0), tokens).scrollDismissesKeyboard((node.int(1).map { value_ScrollDismissesKeyboardMode($0, tokens) } ?? value_ScrollDismissesKeyboardMode(0, tokens))))
    case 368: return AnyView(renderView(node.view(0), tokens).scrollIndicators((node.int(1).map { value_ScrollIndicatorVisibility($0, tokens) } ?? value_ScrollIndicatorVisibility(0, tokens)), axes: (node.int(2).map { value_Axis_Set($0, tokens) } ?? [.vertical, .horizontal])))
    case 369: return AnyView(renderView(node.view(0), tokens).scrollIndicatorsFlash(onAppear: (node.bool(1) ?? false)))
    case 371: return AnyView(renderView(node.view(0), tokens).scrollTargetLayout(isEnabled: (node.bool(1) ?? true)))
    case 372: return AnyView(renderView(node.view(0), tokens).searchCompletion((node.string(1) ?? "")))
    case 374: return AnyView(renderView(node.view(0), tokens).selectionDisabled((node.bool(1) ?? true)))
    case 375: return AnyView(renderView(node.view(0), tokens).shadow(color: (node.int(1).map { value_Color($0, tokens) } ?? Color(.sRGBLinear, white: 0, opacity: 0.33)), radius: (node.cgFloat(2) ?? 0), x: (node.cgFloat(3) ?? 0), y: (node.cgFloat(4) ?? 0)))
    case 376: return AnyView(renderView(node.view(0), tokens).speechAdjustedPitch((node.double(1) ?? 0)))
    case 377: return AnyView(renderView(node.view(0), tokens).speechAlwaysIncludesPunctuation((node.bool(1) ?? true)))
    case 378: return AnyView(renderView(node.view(0), tokens).speechAnnouncementsQueued((node.bool(1) ?? true)))
    case 379: return AnyView(renderView(node.view(0), tokens).speechSpellsOutCharacters((node.bool(1) ?? true)))
    case 380: return AnyView(renderView(node.view(0), tokens).springLoadingBehavior((node.int(1).map { value_SpringLoadingBehavior($0, tokens) } ?? value_SpringLoadingBehavior(0, tokens))))
    case 381: return AnyView(renderView(node.view(0), tokens).strikethrough((node.bool(1) ?? true), pattern: (node.int(2).map { value_Text_LineStyle_Pattern($0, tokens) } ?? .solid), color: node.int(3).map { value_Color($0, tokens) }))
    case 382: return AnyView(renderView(node.view(0), tokens).submitLabel((node.int(1).map { value_SubmitLabel($0, tokens) } ?? value_SubmitLabel(0, tokens))))
    case 383: return AnyView(renderView(node.view(0), tokens).submitScope((node.bool(1) ?? true)))
    case 384: return AnyView(renderView(node.view(0), tokens).swipeActions(edge: (node.int(1).map { value_HorizontalEdge($0, tokens) } ?? .trailing), allowsFullSwipe: (node.bool(2) ?? true), content: { ChildViews(nodes: node.views(3), tokens: tokens) }))
    case 385: return AnyView(renderView(node.view(0), tokens).symbolEffectsRemoved((node.bool(1) ?? true)))
    case 386: return AnyView(renderView(node.view(0), tokens).symbolRenderingMode(node.int(1).map { value_SymbolRenderingMode($0, tokens) }))
    case 387: return AnyView(renderView(node.view(0), tokens).symbolVariant((node.int(1).map { value_SymbolVariants($0, tokens) } ?? value_SymbolVariants(0, tokens))))
    case 388: return AnyView(renderView(node.view(0), tokens).tabItem({ ChildViews(nodes: node.views(1), tokens: tokens) }))
    case 389: return AnyView(renderView(node.view(0), tokens).tableColumnHeaders((node.int(1).map { value_Visibility($0, tokens) } ?? value_Visibility(0, tokens))))
    case 390: return AnyView(renderView(node.view(0), tokens).textCase(node.int(1).map { value_Text_Case($0, tokens) }))
    case 391: return AnyView(renderView(node.view(0), tokens).textScale((node.int(1).map { value_Text_Scale($0, tokens) } ?? value_Text_Scale(0, tokens)), isEnabled: (node.bool(2) ?? true)))
    case 392: return AnyView(renderView(node.view(0), tokens).tint(node.int(1).map { value_Color($0, tokens) }))
    case 393: return AnyView(renderView(node.view(0), tokens).tint(node.int(1).map { value_ShapeStyleColor($0, tokens) }))
    case 394: return AnyView(renderView(node.view(0), tokens).tracking((node.cgFloat(1) ?? 0)))
    case 396: return AnyView(renderView(node.view(0), tokens).transition((node.int(1).map { value_AnyTransition($0, tokens) } ?? value_AnyTransition(0, tokens))))
    case 397: return AnyView(renderView(node.view(0), tokens).truncationMode((node.int(1).map { value_Text_TruncationMode($0, tokens) } ?? value_Text_TruncationMode(0, tokens))))
    case 398: return AnyView(renderView(node.view(0), tokens).typeSelectEquivalent((node.key(1) ?? LocalizedStringKey(""))))
    case 399: return AnyView(renderView(node.view(0), tokens).typeSelectEquivalent((node.string(1) ?? "")))
    case 403: return AnyView(renderView(node.view(0), tokens).typesettingLanguage((node.int(1).map { value_TypesettingLanguage($0, tokens) } ?? value_TypesettingLanguage(0, tokens)), isEnabled: (node.bool(2) ?? true)))
    case 404: return AnyView(renderView(node.view(0), tokens).underline((node.bool(1) ?? true), pattern: (node.int(2).map { value_Text_LineStyle_Pattern($0, tokens) } ?? .solid), color: node.int(3).map { value_Color($0, tokens) }))
    case 405: return AnyView(renderView(node.view(0), tokens).unredacted())
    case 406: return AnyView(renderView(node.view(0), tokens).zIndex((node.double(1) ?? 0)))
    case 407: return AnyView(ViewThatFits(in: (node.int(0).map { value_Axis_Set($0, tokens) } ?? [.horizontal, .vertical]), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
    case 408: return AnyView(ZStack(alignment: (node.int(0).map { value_Alignment($0, tokens) } ?? .center), content: { ChildViews(nodes: node.views(1), tokens: tokens) }))
    default: return AnyView(renderText(node, tokens))
    }
}
