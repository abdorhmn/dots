{ pkgs, ... }:

{
  programs.zsh = {
    enable = true;
    enableCompletion = true;
    syntaxHighlighting.enable = true;
    promptInit = "";

    histSize = 1000000;
    histFile = "$HOME/.cache/zsh_history";

    loginShellInit = ''
      if [ -d "$HOME/RandomBashScripts" ]; then
        export PATH="$HOME/RandomBashScripts:$PATH"
      fi
      if [ -d "$HOME/.cargo/bin" ]; then
        export PATH="$HOME/.cargo/bin:$PATH"
      fi
    '';
  };

  users.users.abdrhmn.shell = pkgs.zsh;

  environment.localBinInPath = true;

  environment.variables.LD_LIBRARY_PATH = "/run/opengl-driver/lib";

  environment.sessionVariables = {
    EDITOR = "nvim";
    VISUAL = "nvim";
    TERMINAL = "foot";
    BROWSER = "firefox";

    XDG_CONFIG_HOME = "$HOME/.config";
    XDG_DATA_HOME = "$HOME/.local/share";
    XDG_CACHE_HOME = "$HOME/.cache";
    ZDOTDIR = "$HOME/.config/zsh";

    LESSHISTFILE = "$HOME/.cache/less_history";
    PYTHON_HISTORY = "$HOME/.local/share/python/history";

    FZF_DEFAULT_OPTS = "--style minimal --color 16 --layout=reverse --height 30% --preview='bat -p --color=always {}'";
    FZF_CTRL_R_OPTS = "--style minimal --color 16 --info inline --no-sort --no-preview";
    MANPAGER = "less -R --use-color -Dd+r -Du+b";
    LESS = "R --use-color -Dd+r -Du+b";
  };

  xdg.mime.defaultApplications = {
    "application/pdf" = "org.pwmt.zathura.desktop";
    "image/jpeg" = "vimiv.desktop";
    "image/png" = "vimiv.desktop";
    "image/webp" = "vimiv.desktop";
    "image/gif" = "vimiv.desktop";
    "image/bmp" = "vimiv.desktop";
    "image/tiff" = "vimiv.desktop";
    "image/svg+xml" = "vimiv.desktop";
  };
}
