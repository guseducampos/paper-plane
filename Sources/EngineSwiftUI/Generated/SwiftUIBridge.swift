import EngineVM
import Foundation
import SwiftUI

func value_AccessibilityChildBehavior(_ id: Int) -> AccessibilityChildBehavior {
    switch id {
    case 1: return AccessibilityChildBehavior.contain
    case 2: return AccessibilityChildBehavior.ignore
    default: return AccessibilityChildBehavior.combine
    }
}

func value_AccessibilityHeadingLevel(_ id: Int) -> AccessibilityHeadingLevel {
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

func value_AccessibilityTextContentType(_ id: Int) -> AccessibilityTextContentType {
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

func value_Alignment(_ id: Int) -> Alignment {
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

func value_AlternatingRowBackgroundBehavior(_ id: Int) -> AlternatingRowBackgroundBehavior {
    switch id {
    case 1: return AlternatingRowBackgroundBehavior.disabled
    case 2: return AlternatingRowBackgroundBehavior.enabled
    default: return AlternatingRowBackgroundBehavior.automatic
    }
}

func value_Angle(_ id: Int) -> Angle {
    switch id {
    default: return Angle.zero
    }
}

func value_Animation(_ id: Int) -> Animation {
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

func value_AnyTransition(_ id: Int) -> AnyTransition {
    switch id {
    case 1: return AnyTransition.opacity
    case 2: return AnyTransition.scale
    case 3: return AnyTransition.slide
    default: return AnyTransition.identity
    }
}

func value_Axis_Set(_ id: Int) -> Axis.Set {
    switch id {
    case 1: return Axis.Set.vertical
    default: return Axis.Set.horizontal
    }
}

func value_BadgeProminence(_ id: Int) -> BadgeProminence {
    switch id {
    case 1: return BadgeProminence.increased
    case 2: return BadgeProminence.standard
    default: return BadgeProminence.decreased
    }
}

func value_BlendMode(_ id: Int) -> BlendMode {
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

func value_ButtonBorderShape(_ id: Int) -> ButtonBorderShape {
    switch id {
    case 1: return ButtonBorderShape.capsule
    case 2: return ButtonBorderShape.circle
    case 3: return ButtonBorderShape.roundedRectangle
    default: return ButtonBorderShape.automatic
    }
}

func value_ButtonRepeatBehavior(_ id: Int) -> ButtonRepeatBehavior {
    switch id {
    case 1: return ButtonRepeatBehavior.disabled
    case 2: return ButtonRepeatBehavior.enabled
    default: return ButtonRepeatBehavior.automatic
    }
}

func value_Color(_ id: Int) -> Color {
    switch id {
    case 1: return Color.black
    case 2: return Color.blue
    case 3: return Color.brown
    case 4: return Color.clear
    case 5: return Color.cyan
    case 6: return Color.gray
    case 7: return Color.green
    case 8: return Color.indigo
    case 9: return Color.mint
    case 10: return Color.orange
    case 11: return Color.pink
    case 12: return Color.primary
    case 13: return Color.purple
    case 14: return Color.red
    case 15: return Color.secondary
    case 16: return Color.teal
    case 17: return Color.white
    case 18: return Color.yellow
    default: return Color.accentColor
    }
}

func value_Color_RGBColorSpace(_ id: Int) -> Color.RGBColorSpace {
    switch id {
    case 1: return Color.RGBColorSpace.sRGB
    case 2: return Color.RGBColorSpace.sRGBLinear
    default: return Color.RGBColorSpace.displayP3
    }
}

func value_ColorRenderingMode(_ id: Int) -> ColorRenderingMode {
    switch id {
    case 1: return ColorRenderingMode.linear
    case 2: return ColorRenderingMode.nonLinear
    default: return ColorRenderingMode.extendedLinear
    }
}

func value_ColorScheme(_ id: Int) -> ColorScheme {
    switch id {
    case 1: return ColorScheme.light
    default: return ColorScheme.dark
    }
}

func value_ContentMarginPlacement(_ id: Int) -> ContentMarginPlacement {
    switch id {
    case 1: return ContentMarginPlacement.scrollContent
    case 2: return ContentMarginPlacement.scrollIndicators
    default: return ContentMarginPlacement.automatic
    }
}

func value_ContentMode(_ id: Int) -> ContentMode {
    switch id {
    case 1: return ContentMode.fit
    default: return ContentMode.fill
    }
}

func value_ContentTransition(_ id: Int) -> ContentTransition {
    switch id {
    case 1: return ContentTransition.interpolate
    case 2: return ContentTransition.opacity
    case 3: return ContentTransition.symbolEffect
    default: return ContentTransition.identity
    }
}

func value_ControlSize(_ id: Int) -> ControlSize {
    switch id {
    case 1: return ControlSize.large
    case 2: return ControlSize.mini
    case 3: return ControlSize.regular
    case 4: return ControlSize.small
    default: return ControlSize.extraLarge
    }
}

func value_DialogSeverity(_ id: Int) -> DialogSeverity {
    switch id {
    case 1: return DialogSeverity.critical
    case 2: return DialogSeverity.standard
    default: return DialogSeverity.automatic
    }
}

func value_DynamicTypeSize(_ id: Int) -> DynamicTypeSize {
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

func value_Edge_Set(_ id: Int) -> Edge.Set {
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

func value_FileDialogBrowserOptions(_ id: Int) -> FileDialogBrowserOptions {
    switch id {
    case 1: return FileDialogBrowserOptions.enumeratePackages
    case 2: return FileDialogBrowserOptions.includeHiddenFiles
    default: return FileDialogBrowserOptions.displayFileExtensions
    }
}

func value_FocusInteractions(_ id: Int) -> FocusInteractions {
    switch id {
    case 1: return FocusInteractions.automatic
    case 2: return FocusInteractions.edit
    default: return FocusInteractions.activate
    }
}

func value_Font(_ id: Int) -> Font {
    switch id {
    case 1: return Font.callout
    case 2: return Font.caption
    case 3: return Font.caption2
    case 4: return Font.footnote
    case 5: return Font.headline
    case 6: return Font.largeTitle
    case 7: return Font.subheadline
    case 8: return Font.title
    case 9: return Font.title2
    case 10: return Font.title3
    default: return Font.body
    }
}

func value_Font_Design(_ id: Int) -> Font.Design {
    switch id {
    case 1: return Font.Design.monospaced
    case 2: return Font.Design.rounded
    case 3: return Font.Design.serif
    default: return Font.Design.`default`
    }
}

func value_Font_Weight(_ id: Int) -> Font.Weight {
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

func value_Font_Width(_ id: Int) -> Font.Width {
    switch id {
    case 1: return Font.Width.condensed
    case 2: return Font.Width.expanded
    case 3: return Font.Width.standard
    default: return Font.Width.compressed
    }
}

func value_HorizontalAlignment(_ id: Int) -> HorizontalAlignment {
    switch id {
    case 1: return HorizontalAlignment.leading
    case 2: return HorizontalAlignment.listRowSeparatorLeading
    case 3: return HorizontalAlignment.listRowSeparatorTrailing
    case 4: return HorizontalAlignment.trailing
    default: return HorizontalAlignment.center
    }
}

func value_HorizontalEdge(_ id: Int) -> HorizontalEdge {
    switch id {
    case 1: return HorizontalEdge.trailing
    default: return HorizontalEdge.leading
    }
}

func value_Image_DynamicRange(_ id: Int) -> Image.DynamicRange {
    switch id {
    case 1: return Image.DynamicRange.high
    case 2: return Image.DynamicRange.standard
    default: return Image.DynamicRange.constrainedHigh
    }
}

func value_Image_Orientation(_ id: Int) -> Image.Orientation {
    switch id {
    case 1: return Image.Orientation.downMirrored
    case 2: return Image.Orientation.left
    case 3: return Image.Orientation.leftMirrored
    case 4: return Image.Orientation.right
    case 5: return Image.Orientation.rightMirrored
    case 6: return Image.Orientation.up
    case 7: return Image.Orientation.upMirrored
    default: return Image.Orientation.down
    }
}

func value_Image_Scale(_ id: Int) -> Image.Scale {
    switch id {
    case 1: return Image.Scale.medium
    case 2: return Image.Scale.small
    default: return Image.Scale.large
    }
}

func value_LayoutDirectionBehavior(_ id: Int) -> LayoutDirectionBehavior {
    switch id {
    case 1: return LayoutDirectionBehavior.mirrors
    default: return LayoutDirectionBehavior.fixed
    }
}

func value_ListItemTint(_ id: Int) -> ListItemTint {
    switch id {
    default: return ListItemTint.monochrome
    }
}

func value_MenuActionDismissBehavior(_ id: Int) -> MenuActionDismissBehavior {
    switch id {
    case 1: return MenuActionDismissBehavior.enabled
    default: return MenuActionDismissBehavior.automatic
    }
}

func value_MenuOrder(_ id: Int) -> MenuOrder {
    switch id {
    case 1: return MenuOrder.fixed
    default: return MenuOrder.automatic
    }
}

func value_PaletteSelectionEffect(_ id: Int) -> PaletteSelectionEffect {
    switch id {
    case 1: return PaletteSelectionEffect.custom
    default: return PaletteSelectionEffect.automatic
    }
}

func value_PinnedScrollableViews(_ id: Int) -> PinnedScrollableViews {
    switch id {
    case 1: return PinnedScrollableViews.sectionHeaders
    default: return PinnedScrollableViews.sectionFooters
    }
}

func value_Prominence(_ id: Int) -> Prominence {
    switch id {
    case 1: return Prominence.standard
    default: return Prominence.increased
    }
}

func value_RedactionReasons(_ id: Int) -> RedactionReasons {
    switch id {
    case 1: return RedactionReasons.placeholder
    case 2: return RedactionReasons.privacy
    default: return RedactionReasons.invalidated
    }
}

func value_SafeAreaRegions(_ id: Int) -> SafeAreaRegions {
    switch id {
    case 1: return SafeAreaRegions.container
    case 2: return SafeAreaRegions.keyboard
    default: return SafeAreaRegions.all
    }
}

func value_ScenePadding(_ id: Int) -> ScenePadding {
    switch id {
    default: return ScenePadding.minimum
    }
}

func value_ScrollBounceBehavior(_ id: Int) -> ScrollBounceBehavior {
    switch id {
    case 1: return ScrollBounceBehavior.automatic
    case 2: return ScrollBounceBehavior.basedOnSize
    default: return ScrollBounceBehavior.always
    }
}

func value_ScrollDismissesKeyboardMode(_ id: Int) -> ScrollDismissesKeyboardMode {
    switch id {
    case 1: return ScrollDismissesKeyboardMode.immediately
    case 2: return ScrollDismissesKeyboardMode.interactively
    case 3: return ScrollDismissesKeyboardMode.never
    default: return ScrollDismissesKeyboardMode.automatic
    }
}

func value_ScrollIndicatorVisibility(_ id: Int) -> ScrollIndicatorVisibility {
    switch id {
    case 1: return ScrollIndicatorVisibility.hidden
    case 2: return ScrollIndicatorVisibility.never
    case 3: return ScrollIndicatorVisibility.visible
    default: return ScrollIndicatorVisibility.automatic
    }
}

func value_ShapeStyleColor(_ id: Int) -> Color {
    switch id {
    case 1: return Color.blue
    case 2: return Color.brown
    case 3: return Color.clear
    case 4: return Color.cyan
    case 5: return Color.gray
    case 6: return Color.green
    case 7: return Color.indigo
    case 8: return Color.mint
    case 9: return Color.orange
    case 10: return Color.pink
    case 11: return Color.purple
    case 12: return Color.red
    case 13: return Color.teal
    case 14: return Color.white
    case 15: return Color.yellow
    default: return Color.black
    }
}

func value_SpringLoadingBehavior(_ id: Int) -> SpringLoadingBehavior {
    switch id {
    case 1: return SpringLoadingBehavior.disabled
    case 2: return SpringLoadingBehavior.enabled
    default: return SpringLoadingBehavior.automatic
    }
}

func value_SubmitLabel(_ id: Int) -> SubmitLabel {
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

func value_SymbolRenderingMode(_ id: Int) -> SymbolRenderingMode {
    switch id {
    case 1: return SymbolRenderingMode.monochrome
    case 2: return SymbolRenderingMode.multicolor
    case 3: return SymbolRenderingMode.palette
    default: return SymbolRenderingMode.hierarchical
    }
}

func value_SymbolVariants(_ id: Int) -> SymbolVariants {
    switch id {
    case 1: return SymbolVariants.fill
    case 2: return SymbolVariants.none
    case 3: return SymbolVariants.rectangle
    case 4: return SymbolVariants.slash
    case 5: return SymbolVariants.square
    default: return SymbolVariants.circle
    }
}

func value_Text_Case(_ id: Int) -> Text.Case {
    switch id {
    case 1: return Text.Case.uppercase
    default: return Text.Case.lowercase
    }
}

func value_Text_DateStyle(_ id: Int) -> Text.DateStyle {
    switch id {
    case 1: return Text.DateStyle.offset
    case 2: return Text.DateStyle.relative
    case 3: return Text.DateStyle.time
    case 4: return Text.DateStyle.timer
    default: return Text.DateStyle.date
    }
}

func value_Text_LineStyle_Pattern(_ id: Int) -> Text.LineStyle.Pattern {
    switch id {
    case 1: return Text.LineStyle.Pattern.dashDot
    case 2: return Text.LineStyle.Pattern.dashDotDot
    case 3: return Text.LineStyle.Pattern.dot
    case 4: return Text.LineStyle.Pattern.solid
    default: return Text.LineStyle.Pattern.dash
    }
}

func value_Text_Scale(_ id: Int) -> Text.Scale {
    switch id {
    case 1: return Text.Scale.secondary
    default: return Text.Scale.`default`
    }
}

func value_Text_TruncationMode(_ id: Int) -> Text.TruncationMode {
    switch id {
    case 1: return Text.TruncationMode.middle
    case 2: return Text.TruncationMode.tail
    default: return Text.TruncationMode.head
    }
}

func value_TextAlignment(_ id: Int) -> TextAlignment {
    switch id {
    case 1: return TextAlignment.leading
    case 2: return TextAlignment.trailing
    default: return TextAlignment.center
    }
}

func value_TypesettingLanguage(_ id: Int) -> TypesettingLanguage {
    switch id {
    default: return TypesettingLanguage.automatic
    }
}

func value_UnitPoint(_ id: Int) -> UnitPoint {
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

func value_VerticalAlignment(_ id: Int) -> VerticalAlignment {
    switch id {
    case 1: return VerticalAlignment.center
    case 2: return VerticalAlignment.firstTextBaseline
    case 3: return VerticalAlignment.lastTextBaseline
    case 4: return VerticalAlignment.top
    default: return VerticalAlignment.bottom
    }
}

func value_VerticalEdge(_ id: Int) -> VerticalEdge {
    switch id {
    case 1: return VerticalEdge.top
    default: return VerticalEdge.bottom
    }
}

func value_VerticalEdge_Set(_ id: Int) -> VerticalEdge.Set {
    switch id {
    case 1: return VerticalEdge.Set.bottom
    case 2: return VerticalEdge.Set.top
    default: return VerticalEdge.Set.all
    }
}

func value_Visibility(_ id: Int) -> Visibility {
    switch id {
    case 1: return Visibility.hidden
    case 2: return Visibility.visible
    default: return Visibility.automatic
    }
}

@MainActor
func renderText(_ node: ViewNode) -> Text {
    switch node.api {
    case 105: return renderText(node.view(0)).accessibilityHeading((node.int(1).map(value_AccessibilityHeadingLevel) ?? value_AccessibilityHeadingLevel(0)))
    case 106: return renderText(node.view(0)).accessibilityLabel((node.string(1).map { LocalizedStringKey($0) } ?? LocalizedStringKey("")))
    case 107: return renderText(node.view(0)).accessibilityLabel((node.string(1) ?? ""))
    case 109: return renderText(node.view(0)).accessibilityTextContentType((node.int(1).map(value_AccessibilityTextContentType) ?? value_AccessibilityTextContentType(0)))
    case 110: return renderText(node.view(0)).baselineOffset((node.cgFloat(1) ?? 0))
    case 111: return renderText(node.view(0)).bold()
    case 112: return renderText(node.view(0)).bold((node.bool(1) ?? false))
    case 113: return renderText(node.view(0)).font(node.int(1).map(value_Font))
    case 114: return renderText(node.view(0)).fontDesign(node.int(1).map(value_Font_Design))
    case 115: return renderText(node.view(0)).fontWeight(node.int(1).map(value_Font_Weight))
    case 116: return renderText(node.view(0)).fontWidth(node.int(1).map(value_Font_Width))
    case 117: return renderText(node.view(0)).foregroundColor(node.int(1).map(value_Color))
    case 118: return renderText(node.view(0)).foregroundStyle((node.int(1).map(value_ShapeStyleColor) ?? value_ShapeStyleColor(0)))
    case 119: return Text((node.string(0).map { LocalizedStringKey($0) } ?? LocalizedStringKey("")), tableName: node.string(1))
    case 120: return Text((node.string(0) ?? ""))
    case 126: return Text(verbatim: (node.string(0) ?? ""))
    case 127: return renderText(node.view(0)).italic()
    case 128: return renderText(node.view(0)).italic((node.bool(1) ?? false))
    case 129: return renderText(node.view(0)).kerning((node.cgFloat(1) ?? 0))
    case 130: return renderText(node.view(0)).monospaced((node.bool(1) ?? true))
    case 131: return renderText(node.view(0)).monospacedDigit()
    case 132: return renderText(node.view(0)).speechAdjustedPitch((node.double(1) ?? 0))
    case 133: return renderText(node.view(0)).speechAlwaysIncludesPunctuation((node.bool(1) ?? true))
    case 134: return renderText(node.view(0)).speechAnnouncementsQueued((node.bool(1) ?? true))
    case 135: return renderText(node.view(0)).speechSpellsOutCharacters((node.bool(1) ?? true))
    case 136: return renderText(node.view(0)).strikethrough((node.bool(1) ?? true), color: node.int(2).map(value_Color))
    case 137: return renderText(node.view(0)).strikethrough((node.bool(1) ?? true), pattern: (node.int(2).map(value_Text_LineStyle_Pattern) ?? value_Text_LineStyle_Pattern(0)), color: node.int(3).map(value_Color))
    case 138: return renderText(node.view(0)).textScale((node.int(1).map(value_Text_Scale) ?? value_Text_Scale(0)), isEnabled: (node.bool(2) ?? true))
    case 139: return renderText(node.view(0)).tracking((node.cgFloat(1) ?? 0))
    case 141: return renderText(node.view(0)).typesettingLanguage((node.int(1).map(value_TypesettingLanguage) ?? value_TypesettingLanguage(0)), isEnabled: (node.bool(2) ?? true))
    case 142: return renderText(node.view(0)).underline((node.bool(1) ?? true), color: node.int(2).map(value_Color))
    case 143: return renderText(node.view(0)).underline((node.bool(1) ?? true), pattern: (node.int(2).map(value_Text_LineStyle_Pattern) ?? value_Text_LineStyle_Pattern(0)), color: node.int(3).map(value_Color))
    default: return Text(verbatim: "")
    }
}

@MainActor
func renderView(_ node: ViewNode) -> AnyView {
    switch node.api {
    case 0: return AnyView(Color((node.string(0) ?? "")))
    case 2: return AnyView(Color((node.int(0).map(value_Color_RGBColorSpace) ?? .sRGB), red: (node.double(1) ?? 0), green: (node.double(2) ?? 0), blue: (node.double(3) ?? 0), opacity: (node.double(4) ?? 1)))
    case 3: return AnyView(Color((node.int(0).map(value_Color_RGBColorSpace) ?? .sRGB), white: (node.double(1) ?? 0), opacity: (node.double(2) ?? 1)))
    case 4: return AnyView(Color((node.int(0).map(value_ShapeStyleColor) ?? value_ShapeStyleColor(0))))
    case 6: return AnyView(Color(hue: (node.double(0) ?? 0), saturation: (node.double(1) ?? 0), brightness: (node.double(2) ?? 0), opacity: (node.double(3) ?? 1)))
    case 8: return AnyView(ControlGroup((node.string(0).map { LocalizedStringKey($0) } ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1)) }))
    case 10: return AnyView(ControlGroup((node.string(0).map { LocalizedStringKey($0) } ?? LocalizedStringKey("")), systemImage: (node.string(1) ?? ""), content: { ChildViews(nodes: node.views(2)) }))
    case 11: return AnyView(ControlGroup((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1)) }))
    case 13: return AnyView(ControlGroup((node.string(0) ?? ""), systemImage: (node.string(1) ?? ""), content: { ChildViews(nodes: node.views(2)) }))
    case 18: return AnyView(ControlGroup(content: { ChildViews(nodes: node.views(0)) }))
    case 19: return AnyView(ControlGroup(content: { ChildViews(nodes: node.views(0)) }, label: { ChildViews(nodes: node.views(1)) }))
    case 20: return AnyView(Divider())
    case 21: return AnyView(EmptyView())
    case 23: return AnyView(Form(content: { ChildViews(nodes: node.views(0)) }))
    case 24: return AnyView(Grid(alignment: (node.int(0).map(value_Alignment) ?? .center), horizontalSpacing: node.cgFloat(1), verticalSpacing: node.cgFloat(2), content: { ChildViews(nodes: node.views(3)) }))
    case 25: return AnyView(GridRow(alignment: node.int(0).map(value_VerticalAlignment), content: { ChildViews(nodes: node.views(1)) }))
    case 31: return AnyView(GroupBox(content: { ChildViews(nodes: node.views(0)) }, label: { ChildViews(nodes: node.views(1)) }))
    case 33: return AnyView(HStack(alignment: (node.int(0).map(value_VerticalAlignment) ?? .center), spacing: node.cgFloat(1), content: { ChildViews(nodes: node.views(2)) }))
    case 34: return AnyView(Image((node.string(0) ?? "")))
    case 36: return AnyView(Image((node.string(0) ?? ""), variableValue: node.double(1)))
    case 42: return AnyView(Image(decorative: (node.string(0) ?? "")))
    case 43: return AnyView(Image(decorative: (node.string(0) ?? ""), variableValue: node.double(1)))
    case 47: return AnyView(Image(systemName: (node.string(0) ?? "")))
    case 48: return AnyView(Image(systemName: (node.string(0) ?? ""), variableValue: node.double(1)))
    case 59: return AnyView(Label(title: { ChildViews(nodes: node.views(0)) }, icon: { ChildViews(nodes: node.views(1)) }))
    case 67: return AnyView(LabeledContent(content: { ChildViews(nodes: node.views(0)) }, label: { ChildViews(nodes: node.views(1)) }))
    case 68: return AnyView(LazyHStack(alignment: (node.int(0).map(value_VerticalAlignment) ?? .center), spacing: node.cgFloat(1), pinnedViews: (node.int(2).map(value_PinnedScrollableViews) ?? .init()), content: { ChildViews(nodes: node.views(3)) }))
    case 69: return AnyView(LazyVStack(alignment: (node.int(0).map(value_HorizontalAlignment) ?? .center), spacing: node.cgFloat(1), pinnedViews: (node.int(2).map(value_PinnedScrollableViews) ?? .init()), content: { ChildViews(nodes: node.views(3)) }))
    case 70: return AnyView(Menu((node.string(0).map { LocalizedStringKey($0) } ?? LocalizedStringKey("")), content: { ChildViews(nodes: node.views(1)) }))
    case 76: return AnyView(Menu((node.string(0) ?? ""), content: { ChildViews(nodes: node.views(1)) }))
    case 87: return AnyView(Menu(content: { ChildViews(nodes: node.views(0)) }, label: { ChildViews(nodes: node.views(1)) }))
    case 98: return AnyView(NavigationLink(destination: { ChildViews(nodes: node.views(0)) }, label: { ChildViews(nodes: node.views(1)) }))
    case 101: return AnyView(NavigationStack(root: { ChildViews(nodes: node.views(0)) }))
    case 102: return AnyView(ScrollView((node.int(0).map(value_Axis_Set) ?? .vertical), content: { ChildViews(nodes: node.views(1)) }))
    case 103: return AnyView(ScrollView((node.int(0).map(value_Axis_Set) ?? .vertical), showsIndicators: (node.bool(1) ?? true), content: { ChildViews(nodes: node.views(2)) }))
    case 104: return AnyView(Spacer(minLength: node.cgFloat(0)))
    case 144: return AnyView(VStack(alignment: (node.int(0).map(value_HorizontalAlignment) ?? .center), spacing: node.cgFloat(1), content: { ChildViews(nodes: node.views(2)) }))
    case 145: return AnyView(renderView(node.view(0)).accentColor(node.int(1).map(value_Color)))
    case 146: return AnyView(renderView(node.view(0)).accessibilityActions({ ChildViews(nodes: node.views(1)) }))
    case 147: return AnyView(renderView(node.view(0)).accessibilityChildren(children: { ChildViews(nodes: node.views(1)) }))
    case 148: return AnyView(renderView(node.view(0)).accessibilityElement(children: (node.int(1).map(value_AccessibilityChildBehavior) ?? .ignore)))
    case 149: return AnyView(renderView(node.view(0)).accessibilityIgnoresInvertColors((node.bool(1) ?? true)))
    case 150: return AnyView(renderView(node.view(0)).accessibilityRepresentation(representation: { ChildViews(nodes: node.views(1)) }))
    case 151: return AnyView(renderView(node.view(0)).accessibilityShowsLargeContentViewer())
    case 152: return AnyView(renderView(node.view(0)).accessibilityShowsLargeContentViewer({ ChildViews(nodes: node.views(1)) }))
    case 153: return AnyView(renderView(node.view(0)).allowedDynamicRange(node.int(1).map(value_Image_DynamicRange)))
    case 154: return AnyView(renderView(node.view(0)).allowsHitTesting((node.bool(1) ?? false)))
    case 155: return AnyView(renderView(node.view(0)).allowsTightening((node.bool(1) ?? false)))
    case 156: return AnyView(renderView(node.view(0)).alternatingRowBackgrounds((node.int(1).map(value_AlternatingRowBackgroundBehavior) ?? .enabled)))
    case 157: return AnyView(renderView(node.view(0)).animation(node.int(1).map(value_Animation)))
    case 160: return AnyView(renderView(node.view(0)).aspectRatio(node.cgFloat(1), contentMode: (node.int(2).map(value_ContentMode) ?? value_ContentMode(0))))
    case 162: return AnyView(renderView(node.view(0)).autocorrectionDisabled((node.bool(1) ?? true)))
    case 164: return AnyView(renderView(node.view(0)).background((node.int(1).map(value_ShapeStyleColor) ?? value_ShapeStyleColor(0)), ignoresSafeAreaEdges: (node.int(2).map(value_Edge_Set) ?? .all)))
    case 166: return AnyView(renderView(node.view(0)).background(alignment: (node.int(1).map(value_Alignment) ?? .center), content: { ChildViews(nodes: node.views(2)) }))
    case 167: return AnyView(renderView(node.view(0)).background(ignoresSafeAreaEdges: (node.int(1).map(value_Edge_Set) ?? .all)))
    case 169: return AnyView(renderView(node.view(0)).backgroundStyle((node.int(1).map(value_ShapeStyleColor) ?? value_ShapeStyleColor(0))))
    case 170: return AnyView(renderView(node.view(0)).badge((node.int(1) ?? 0)))
    case 171: return AnyView(renderView(node.view(0)).badge(node.string(1).map { LocalizedStringKey($0) }))
    case 172: return AnyView(renderView(node.view(0)).badge(node.string(1)))
    case 174: return AnyView(renderView(node.view(0)).badgeProminence((node.int(1).map(value_BadgeProminence) ?? value_BadgeProminence(0))))
    case 175: return AnyView(renderView(node.view(0)).baselineOffset((node.cgFloat(1) ?? 0)))
    case 176: return AnyView(renderView(node.view(0)).blendMode((node.int(1).map(value_BlendMode) ?? value_BlendMode(0))))
    case 177: return AnyView(renderView(node.view(0)).blur(radius: (node.cgFloat(1) ?? 0), opaque: (node.bool(2) ?? false)))
    case 178: return AnyView(renderView(node.view(0)).bold((node.bool(1) ?? true)))
    case 179: return AnyView(renderView(node.view(0)).border((node.int(1).map(value_ShapeStyleColor) ?? value_ShapeStyleColor(0)), width: (node.cgFloat(2) ?? 1)))
    case 180: return AnyView(renderView(node.view(0)).brightness((node.double(1) ?? 0)))
    case 181: return AnyView(renderView(node.view(0)).buttonBorderShape((node.int(1).map(value_ButtonBorderShape) ?? value_ButtonBorderShape(0))))
    case 182: return AnyView(renderView(node.view(0)).buttonRepeatBehavior((node.int(1).map(value_ButtonRepeatBehavior) ?? value_ButtonRepeatBehavior(0))))
    case 183: return AnyView(renderView(node.view(0)).clipped(antialiased: (node.bool(1) ?? false)))
    case 184: return AnyView(renderView(node.view(0)).colorInvert())
    case 185: return AnyView(renderView(node.view(0)).colorMultiply((node.int(1).map(value_Color) ?? value_Color(0))))
    case 186: return AnyView(renderView(node.view(0)).colorScheme((node.int(1).map(value_ColorScheme) ?? value_ColorScheme(0))))
    case 187: return AnyView(renderView(node.view(0)).compositingGroup())
    case 188: return AnyView(renderView(node.view(0)).containerRelativeFrame((node.int(1).map(value_Axis_Set) ?? value_Axis_Set(0)), alignment: (node.int(2).map(value_Alignment) ?? .center)))
    case 190: return AnyView(renderView(node.view(0)).containerRelativeFrame((node.int(1).map(value_Axis_Set) ?? value_Axis_Set(0)), count: (node.int(2) ?? 0), span: (node.int(3) ?? 1), spacing: (node.cgFloat(4) ?? 0), alignment: (node.int(5).map(value_Alignment) ?? .center)))
    case 191: return AnyView(renderView(node.view(0)).contentMargins((node.cgFloat(1) ?? 0), for: (node.int(2).map(value_ContentMarginPlacement) ?? .automatic)))
    case 192: return AnyView(renderView(node.view(0)).contentMargins((node.int(1).map(value_Edge_Set) ?? .all), node.cgFloat(2), for: (node.int(3).map(value_ContentMarginPlacement) ?? .automatic)))
    case 194: return AnyView(renderView(node.view(0)).contentTransition((node.int(1).map(value_ContentTransition) ?? value_ContentTransition(0))))
    case 197: return AnyView(renderView(node.view(0)).contextMenu(menuItems: { ChildViews(nodes: node.views(1)) }))
    case 198: return AnyView(renderView(node.view(0)).contextMenu(menuItems: { ChildViews(nodes: node.views(1)) }, preview: { ChildViews(nodes: node.views(2)) }))
    case 199: return AnyView(renderView(node.view(0)).contrast((node.double(1) ?? 0)))
    case 200: return AnyView(renderView(node.view(0)).controlSize((node.int(1).map(value_ControlSize) ?? value_ControlSize(0))))
    case 201: return AnyView(renderView(node.view(0)).cornerRadius((node.cgFloat(1) ?? 0), antialiased: (node.bool(2) ?? true)))
    case 202: return AnyView(renderView(node.view(0)).defaultScrollAnchor(node.int(1).map(value_UnitPoint)))
    case 203: return AnyView(renderView(node.view(0)).deleteDisabled((node.bool(1) ?? false)))
    case 204: return AnyView(renderView(node.view(0)).dialogSeverity((node.int(1).map(value_DialogSeverity) ?? value_DialogSeverity(0))))
    case 205: return AnyView(renderView(node.view(0)).disableAutocorrection(node.bool(1)))
    case 206: return AnyView(renderView(node.view(0)).disabled((node.bool(1) ?? false)))
    case 207: return AnyView(renderView(node.view(0)).drawingGroup(opaque: (node.bool(1) ?? false), colorMode: (node.int(2).map(value_ColorRenderingMode) ?? .nonLinear)))
    case 209: return AnyView(renderView(node.view(0)).dynamicTypeSize((node.int(1).map(value_DynamicTypeSize) ?? value_DynamicTypeSize(0))))
    case 210: return AnyView(renderView(node.view(0)).edgesIgnoringSafeArea((node.int(1).map(value_Edge_Set) ?? value_Edge_Set(0))))
    case 211: return AnyView(renderView(node.view(0)).fileDialogBrowserOptions((node.int(1).map(value_FileDialogBrowserOptions) ?? value_FileDialogBrowserOptions(0))))
    case 212: return AnyView(renderView(node.view(0)).fileDialogConfirmationLabel((node.string(1).map { LocalizedStringKey($0) } ?? LocalizedStringKey(""))))
    case 213: return AnyView(renderView(node.view(0)).fileDialogConfirmationLabel((node.string(1) ?? "")))
    case 216: return AnyView(renderView(node.view(0)).fileDialogCustomizationID((node.string(1) ?? "")))
    case 217: return AnyView(renderView(node.view(0)).fileDialogImportsUnresolvedAliases((node.bool(1) ?? false)))
    case 218: return AnyView(renderView(node.view(0)).fileDialogMessage((node.string(1).map { LocalizedStringKey($0) } ?? LocalizedStringKey(""))))
    case 219: return AnyView(renderView(node.view(0)).fileDialogMessage((node.string(1) ?? "")))
    case 222: return AnyView(renderView(node.view(0)).fileExporterFilenameLabel((node.string(1).map { LocalizedStringKey($0) } ?? LocalizedStringKey(""))))
    case 223: return AnyView(renderView(node.view(0)).fileExporterFilenameLabel((node.string(1) ?? "")))
    case 226: return AnyView(renderView(node.view(0)).fixedSize())
    case 227: return AnyView(renderView(node.view(0)).fixedSize(horizontal: (node.bool(1) ?? false), vertical: (node.bool(2) ?? false)))
    case 228: return AnyView(renderView(node.view(0)).flipsForRightToLeftLayoutDirection((node.bool(1) ?? false)))
    case 229: return AnyView(renderView(node.view(0)).focusEffectDisabled((node.bool(1) ?? true)))
    case 230: return AnyView(renderView(node.view(0)).focusSection())
    case 231: return AnyView(renderView(node.view(0)).focusable((node.bool(1) ?? true)))
    case 232: return AnyView(renderView(node.view(0)).focusable((node.bool(1) ?? true), interactions: (node.int(2).map(value_FocusInteractions) ?? value_FocusInteractions(0))))
    case 233: return AnyView(renderView(node.view(0)).font(node.int(1).map(value_Font)))
    case 234: return AnyView(renderView(node.view(0)).fontDesign(node.int(1).map(value_Font_Design)))
    case 235: return AnyView(renderView(node.view(0)).fontWeight(node.int(1).map(value_Font_Weight)))
    case 236: return AnyView(renderView(node.view(0)).fontWidth(node.int(1).map(value_Font_Width)))
    case 237: return AnyView(renderView(node.view(0)).foregroundColor(node.int(1).map(value_Color)))
    case 238: return AnyView(renderView(node.view(0)).foregroundStyle((node.int(1).map(value_ShapeStyleColor) ?? value_ShapeStyleColor(0))))
    case 239: return AnyView(renderView(node.view(0)).foregroundStyle((node.int(1).map(value_ShapeStyleColor) ?? value_ShapeStyleColor(0)), (node.int(2).map(value_ShapeStyleColor) ?? value_ShapeStyleColor(0))))
    case 240: return AnyView(renderView(node.view(0)).foregroundStyle((node.int(1).map(value_ShapeStyleColor) ?? value_ShapeStyleColor(0)), (node.int(2).map(value_ShapeStyleColor) ?? value_ShapeStyleColor(0)), (node.int(3).map(value_ShapeStyleColor) ?? value_ShapeStyleColor(0))))
    case 241: return AnyView(renderView(node.view(0)).frame(minWidth: node.cgFloat(1), idealWidth: node.cgFloat(2), maxWidth: node.cgFloat(3), minHeight: node.cgFloat(4), idealHeight: node.cgFloat(5), maxHeight: node.cgFloat(6), alignment: (node.int(7).map(value_Alignment) ?? .center)))
    case 242: return AnyView(renderView(node.view(0)).frame(width: node.cgFloat(1), height: node.cgFloat(2), alignment: (node.int(3).map(value_Alignment) ?? .center)))
    case 243: return AnyView(renderView(node.view(0)).geometryGroup())
    case 244: return AnyView(renderView(node.view(0)).grayscale((node.double(1) ?? 0)))
    case 245: return AnyView(renderView(node.view(0)).gridCellAnchor((node.int(1).map(value_UnitPoint) ?? value_UnitPoint(0))))
    case 246: return AnyView(renderView(node.view(0)).gridCellUnsizedAxes((node.int(1).map(value_Axis_Set) ?? value_Axis_Set(0))))
    case 247: return AnyView(renderView(node.view(0)).gridColumnAlignment((node.int(1).map(value_HorizontalAlignment) ?? value_HorizontalAlignment(0))))
    case 248: return AnyView(renderView(node.view(0)).headerProminence((node.int(1).map(value_Prominence) ?? value_Prominence(0))))
    case 249: return AnyView(renderView(node.view(0)).help((node.string(1).map { LocalizedStringKey($0) } ?? LocalizedStringKey(""))))
    case 250: return AnyView(renderView(node.view(0)).help((node.string(1) ?? "")))
    case 252: return AnyView(renderView(node.view(0)).hidden())
    case 253: return AnyView(renderView(node.view(0)).horizontalRadioGroupLayout())
    case 254: return AnyView(renderView(node.view(0)).hueRotation((node.int(1).map(value_Angle) ?? value_Angle(0))))
    case 255: return AnyView(renderView(node.view(0)).ignoresSafeArea((node.int(1).map(value_SafeAreaRegions) ?? .all), edges: (node.int(2).map(value_Edge_Set) ?? .all)))
    case 256: return AnyView(renderView(node.view(0)).imageScale((node.int(1).map(value_Image_Scale) ?? value_Image_Scale(0))))
    case 257: return AnyView(renderView(node.view(0)).inspectorColumnWidth((node.cgFloat(1) ?? 0)))
    case 258: return AnyView(renderView(node.view(0)).inspectorColumnWidth(min: node.cgFloat(1), ideal: (node.cgFloat(2) ?? 0), max: node.cgFloat(3)))
    case 259: return AnyView(renderView(node.view(0)).interactionActivityTrackingTag((node.string(1) ?? "")))
    case 260: return AnyView(renderView(node.view(0)).invalidatableContent((node.bool(1) ?? true)))
    case 261: return AnyView(renderView(node.view(0)).italic((node.bool(1) ?? true)))
    case 262: return AnyView(renderView(node.view(0)).kerning((node.cgFloat(1) ?? 0)))
    case 263: return AnyView(renderView(node.view(0)).labelsHidden())
    case 264: return AnyView(renderView(node.view(0)).layoutDirectionBehavior((node.int(1).map(value_LayoutDirectionBehavior) ?? value_LayoutDirectionBehavior(0))))
    case 265: return AnyView(renderView(node.view(0)).layoutPriority((node.double(1) ?? 0)))
    case 266: return AnyView(renderView(node.view(0)).lineLimit((node.int(1) ?? 0), reservesSpace: (node.bool(2) ?? false)))
    case 267: return AnyView(renderView(node.view(0)).lineLimit(node.int(1)))
    case 269: return AnyView(renderView(node.view(0)).lineSpacing((node.cgFloat(1) ?? 0)))
    case 270: return AnyView(renderView(node.view(0)).listItemTint(node.int(1).map(value_Color)))
    case 271: return AnyView(renderView(node.view(0)).listItemTint(node.int(1).map(value_ListItemTint)))
    case 272: return AnyView(renderView(node.view(0)).listRowSeparator((node.int(1).map(value_Visibility) ?? value_Visibility(0)), edges: (node.int(2).map(value_VerticalEdge_Set) ?? .all)))
    case 273: return AnyView(renderView(node.view(0)).listRowSeparatorTint(node.int(1).map(value_Color), edges: (node.int(2).map(value_VerticalEdge_Set) ?? .all)))
    case 274: return AnyView(renderView(node.view(0)).listSectionSeparator((node.int(1).map(value_Visibility) ?? value_Visibility(0)), edges: (node.int(2).map(value_VerticalEdge_Set) ?? .all)))
    case 275: return AnyView(renderView(node.view(0)).listSectionSeparatorTint(node.int(1).map(value_Color), edges: (node.int(2).map(value_VerticalEdge_Set) ?? .all)))
    case 276: return AnyView(renderView(node.view(0)).luminanceToAlpha())
    case 278: return AnyView(renderView(node.view(0)).mask(alignment: (node.int(1).map(value_Alignment) ?? .center), { ChildViews(nodes: node.views(2)) }))
    case 279: return AnyView(renderView(node.view(0)).menuActionDismissBehavior((node.int(1).map(value_MenuActionDismissBehavior) ?? value_MenuActionDismissBehavior(0))))
    case 280: return AnyView(renderView(node.view(0)).menuIndicator((node.int(1).map(value_Visibility) ?? value_Visibility(0))))
    case 281: return AnyView(renderView(node.view(0)).menuOrder((node.int(1).map(value_MenuOrder) ?? value_MenuOrder(0))))
    case 282: return AnyView(renderView(node.view(0)).minimumScaleFactor((node.cgFloat(1) ?? 0)))
    case 283: return AnyView(renderView(node.view(0)).monospaced((node.bool(1) ?? true)))
    case 284: return AnyView(renderView(node.view(0)).monospacedDigit())
    case 285: return AnyView(renderView(node.view(0)).moveDisabled((node.bool(1) ?? false)))
    case 286: return AnyView(renderView(node.view(0)).multilineTextAlignment((node.int(1).map(value_TextAlignment) ?? value_TextAlignment(0))))
    case 287: return AnyView(renderView(node.view(0)).navigationLinkIndicatorVisibility((node.int(1).map(value_Visibility) ?? value_Visibility(0))))
    case 288: return AnyView(renderView(node.view(0)).navigationSplitViewColumnWidth((node.cgFloat(1) ?? 0)))
    case 289: return AnyView(renderView(node.view(0)).navigationSplitViewColumnWidth(min: node.cgFloat(1), ideal: (node.cgFloat(2) ?? 0), max: node.cgFloat(3)))
    case 291: return AnyView(renderView(node.view(0)).offset(x: (node.cgFloat(1) ?? 0), y: (node.cgFloat(2) ?? 0)))
    case 292: return AnyView(renderView(node.view(0)).onAppear())
    case 293: return AnyView(renderView(node.view(0)).onDisappear())
    case 294: return AnyView(renderView(node.view(0)).opacity((node.double(1) ?? 0)))
    case 296: return AnyView(renderView(node.view(0)).overlay((node.int(1).map(value_ShapeStyleColor) ?? value_ShapeStyleColor(0)), ignoresSafeAreaEdges: (node.int(2).map(value_Edge_Set) ?? .all)))
    case 298: return AnyView(renderView(node.view(0)).overlay(alignment: (node.int(1).map(value_Alignment) ?? .center), content: { ChildViews(nodes: node.views(2)) }))
    case 299: return AnyView(renderView(node.view(0)).padding((node.cgFloat(1) ?? 0)))
    case 301: return AnyView(renderView(node.view(0)).padding((node.int(1).map(value_Edge_Set) ?? .all), node.cgFloat(2)))
    case 302: return AnyView(renderView(node.view(0)).paletteSelectionEffect((node.int(1).map(value_PaletteSelectionEffect) ?? value_PaletteSelectionEffect(0))))
    case 304: return AnyView(renderView(node.view(0)).position(x: (node.cgFloat(1) ?? 0), y: (node.cgFloat(2) ?? 0)))
    case 305: return AnyView(renderView(node.view(0)).privacySensitive((node.bool(1) ?? true)))
    case 306: return AnyView(renderView(node.view(0)).redacted(reason: (node.int(1).map(value_RedactionReasons) ?? value_RedactionReasons(0))))
    case 307: return AnyView(renderView(node.view(0)).rotationEffect((node.int(1).map(value_Angle) ?? value_Angle(0)), anchor: (node.int(2).map(value_UnitPoint) ?? .center)))
    case 308: return AnyView(renderView(node.view(0)).safeAreaInset(edge: (node.int(1).map(value_HorizontalEdge) ?? value_HorizontalEdge(0)), alignment: (node.int(2).map(value_VerticalAlignment) ?? .center), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4)) }))
    case 309: return AnyView(renderView(node.view(0)).safeAreaInset(edge: (node.int(1).map(value_VerticalEdge) ?? value_VerticalEdge(0)), alignment: (node.int(2).map(value_HorizontalAlignment) ?? .center), spacing: node.cgFloat(3), content: { ChildViews(nodes: node.views(4)) }))
    case 310: return AnyView(renderView(node.view(0)).safeAreaPadding((node.cgFloat(1) ?? 0)))
    case 312: return AnyView(renderView(node.view(0)).safeAreaPadding((node.int(1).map(value_Edge_Set) ?? .all), node.cgFloat(2)))
    case 313: return AnyView(renderView(node.view(0)).saturation((node.double(1) ?? 0)))
    case 314: return AnyView(renderView(node.view(0)).scaleEffect((node.cgFloat(1) ?? 0), anchor: (node.int(2).map(value_UnitPoint) ?? .center)))
    case 316: return AnyView(renderView(node.view(0)).scaleEffect(x: (node.cgFloat(1) ?? 1.0), y: (node.cgFloat(2) ?? 1.0), anchor: (node.int(3).map(value_UnitPoint) ?? .center)))
    case 317: return AnyView(renderView(node.view(0)).scaledToFill())
    case 318: return AnyView(renderView(node.view(0)).scaledToFit())
    case 319: return AnyView(renderView(node.view(0)).scenePadding((node.int(1).map(value_Edge_Set) ?? .all)))
    case 320: return AnyView(renderView(node.view(0)).scenePadding((node.int(1).map(value_ScenePadding) ?? value_ScenePadding(0)), edges: (node.int(2).map(value_Edge_Set) ?? .all)))
    case 321: return AnyView(renderView(node.view(0)).scrollBounceBehavior((node.int(1).map(value_ScrollBounceBehavior) ?? value_ScrollBounceBehavior(0)), axes: (node.int(2).map(value_Axis_Set) ?? [.vertical])))
    case 322: return AnyView(renderView(node.view(0)).scrollClipDisabled((node.bool(1) ?? true)))
    case 323: return AnyView(renderView(node.view(0)).scrollContentBackground((node.int(1).map(value_Visibility) ?? value_Visibility(0))))
    case 324: return AnyView(renderView(node.view(0)).scrollDisabled((node.bool(1) ?? false)))
    case 325: return AnyView(renderView(node.view(0)).scrollDismissesKeyboard((node.int(1).map(value_ScrollDismissesKeyboardMode) ?? value_ScrollDismissesKeyboardMode(0))))
    case 326: return AnyView(renderView(node.view(0)).scrollIndicators((node.int(1).map(value_ScrollIndicatorVisibility) ?? value_ScrollIndicatorVisibility(0)), axes: (node.int(2).map(value_Axis_Set) ?? [.vertical, .horizontal])))
    case 327: return AnyView(renderView(node.view(0)).scrollIndicatorsFlash(onAppear: (node.bool(1) ?? false)))
    case 329: return AnyView(renderView(node.view(0)).scrollTargetLayout(isEnabled: (node.bool(1) ?? true)))
    case 330: return AnyView(renderView(node.view(0)).searchCompletion((node.string(1) ?? "")))
    case 332: return AnyView(renderView(node.view(0)).selectionDisabled((node.bool(1) ?? true)))
    case 333: return AnyView(renderView(node.view(0)).shadow(color: (node.int(1).map(value_Color) ?? Color(.sRGBLinear, white: 0, opacity: 0.33)), radius: (node.cgFloat(2) ?? 0), x: (node.cgFloat(3) ?? 0), y: (node.cgFloat(4) ?? 0)))
    case 334: return AnyView(renderView(node.view(0)).speechAdjustedPitch((node.double(1) ?? 0)))
    case 335: return AnyView(renderView(node.view(0)).speechAlwaysIncludesPunctuation((node.bool(1) ?? true)))
    case 336: return AnyView(renderView(node.view(0)).speechAnnouncementsQueued((node.bool(1) ?? true)))
    case 337: return AnyView(renderView(node.view(0)).speechSpellsOutCharacters((node.bool(1) ?? true)))
    case 338: return AnyView(renderView(node.view(0)).springLoadingBehavior((node.int(1).map(value_SpringLoadingBehavior) ?? value_SpringLoadingBehavior(0))))
    case 339: return AnyView(renderView(node.view(0)).strikethrough((node.bool(1) ?? true), pattern: (node.int(2).map(value_Text_LineStyle_Pattern) ?? .solid), color: node.int(3).map(value_Color)))
    case 340: return AnyView(renderView(node.view(0)).submitLabel((node.int(1).map(value_SubmitLabel) ?? value_SubmitLabel(0))))
    case 341: return AnyView(renderView(node.view(0)).submitScope((node.bool(1) ?? true)))
    case 342: return AnyView(renderView(node.view(0)).swipeActions(edge: (node.int(1).map(value_HorizontalEdge) ?? .trailing), allowsFullSwipe: (node.bool(2) ?? true), content: { ChildViews(nodes: node.views(3)) }))
    case 343: return AnyView(renderView(node.view(0)).symbolEffectsRemoved((node.bool(1) ?? true)))
    case 344: return AnyView(renderView(node.view(0)).symbolRenderingMode(node.int(1).map(value_SymbolRenderingMode)))
    case 345: return AnyView(renderView(node.view(0)).symbolVariant((node.int(1).map(value_SymbolVariants) ?? value_SymbolVariants(0))))
    case 346: return AnyView(renderView(node.view(0)).tabItem({ ChildViews(nodes: node.views(1)) }))
    case 347: return AnyView(renderView(node.view(0)).tableColumnHeaders((node.int(1).map(value_Visibility) ?? value_Visibility(0))))
    case 348: return AnyView(renderView(node.view(0)).textCase(node.int(1).map(value_Text_Case)))
    case 349: return AnyView(renderView(node.view(0)).textScale((node.int(1).map(value_Text_Scale) ?? value_Text_Scale(0)), isEnabled: (node.bool(2) ?? true)))
    case 350: return AnyView(renderView(node.view(0)).tint(node.int(1).map(value_Color)))
    case 351: return AnyView(renderView(node.view(0)).tint(node.int(1).map(value_ShapeStyleColor)))
    case 352: return AnyView(renderView(node.view(0)).tracking((node.cgFloat(1) ?? 0)))
    case 354: return AnyView(renderView(node.view(0)).transition((node.int(1).map(value_AnyTransition) ?? value_AnyTransition(0))))
    case 355: return AnyView(renderView(node.view(0)).truncationMode((node.int(1).map(value_Text_TruncationMode) ?? value_Text_TruncationMode(0))))
    case 356: return AnyView(renderView(node.view(0)).typeSelectEquivalent((node.string(1).map { LocalizedStringKey($0) } ?? LocalizedStringKey(""))))
    case 357: return AnyView(renderView(node.view(0)).typeSelectEquivalent((node.string(1) ?? "")))
    case 361: return AnyView(renderView(node.view(0)).typesettingLanguage((node.int(1).map(value_TypesettingLanguage) ?? value_TypesettingLanguage(0)), isEnabled: (node.bool(2) ?? true)))
    case 362: return AnyView(renderView(node.view(0)).underline((node.bool(1) ?? true), pattern: (node.int(2).map(value_Text_LineStyle_Pattern) ?? .solid), color: node.int(3).map(value_Color)))
    case 363: return AnyView(renderView(node.view(0)).unredacted())
    case 364: return AnyView(renderView(node.view(0)).zIndex((node.double(1) ?? 0)))
    case 365: return AnyView(ViewThatFits(in: (node.int(0).map(value_Axis_Set) ?? [.horizontal, .vertical]), content: { ChildViews(nodes: node.views(1)) }))
    case 366: return AnyView(ZStack(alignment: (node.int(0).map(value_Alignment) ?? .center), content: { ChildViews(nodes: node.views(1)) }))
    default: return AnyView(renderText(node))
    }
}
