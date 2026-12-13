// Local SVG assets keep controls consistent across system fonts and emoji renderers.
@ComponentV2
export struct ControlIcon {
  @Param iconName: string = 'play';
  @Param edge: number = 24;
  @Param dark: boolean = false;
  build() {
    Image($rawfile('icons/' + this.iconName + (this.dark ? '_dark' : '') + '.svg'))
      .width(this.edge).height(this.edge).objectFit(ImageFit.Contain)
      .draggable(false).accessibilityLevel('no')
  }
}
