{
  mkMap = mode: key: action: desc: {
    inherit mode key action;
    options.desc = desc;
  };

  raw = lua: { __raw = lua; };
}
