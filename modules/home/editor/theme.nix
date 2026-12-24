_:
let
  palette = {
    background = "#14161b";
    foreground = "#e0e2ea";
    muted = "#9b9ea4";
    red = "#ffc0b9";
    green = "#b3f6c0";
    yellow = "#fce094";
    blue = "#a6dbff";
    pink = "#ffcaff";
    cyan = "#8cf8f7";
  };
in
{
  programs.nixvim.highlightOverride = {
    Comment = {
      fg = palette.muted;
      italic = true;
    };
    Constant.fg = palette.yellow;
    String.fg = palette.green;
    Character.fg = palette.green;
    Number.fg = palette.blue;
    Boolean.fg = palette.yellow;
    Float.fg = palette.blue;
    Identifier.fg = palette.foreground;
    Function.fg = palette.blue;
    Statement.fg = palette.pink;
    Operator.fg = palette.pink;
    Type.fg = palette.cyan;
    Special.fg = palette.cyan;
    Underlined = {
      fg = palette.cyan;
      underline = true;
    };
    Error = {
      fg = palette.red;
      bold = true;
    };
    Todo = {
      fg = palette.background;
      bg = palette.yellow;
      bold = true;
    };

    "@variable".fg = palette.foreground;
    "@variable.nix".fg = palette.blue;
    "@variable.builtin".fg = palette.red;
    "@variable.parameter".fg = palette.foreground;
    "@variable.member".fg = palette.cyan;
    "@constant".fg = palette.yellow;
    "@constant.builtin".fg = palette.yellow;
    "@module".fg = palette.cyan;
    "@string".fg = palette.green;
    "@string.escape".fg = palette.yellow;
    "@boolean".fg = palette.yellow;
    "@number".fg = palette.blue;
    "@number.float".fg = palette.blue;
    "@function".fg = palette.blue;
    "@function.builtin".fg = palette.cyan;
    "@function.call".fg = palette.blue;
    "@constructor".fg = palette.cyan;
    "@keyword".fg = palette.pink;
    "@keyword.function".fg = palette.pink;
    "@keyword.operator".fg = palette.pink;
    "@operator".fg = palette.pink;
    "@type".fg = palette.cyan;
    "@type.builtin".fg = palette.cyan;
    "@property".fg = palette.cyan;
    "@attribute".fg = palette.yellow;
    "@tag".fg = palette.blue;
    "@tag.attribute".fg = palette.yellow;
    "@markup.link" = {
      fg = palette.cyan;
      underline = true;
    };
  };
}
