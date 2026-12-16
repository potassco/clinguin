% ============================================================================
% MENU BAR TEMPLATE
%
% Enable it in ui.lp:
%     #include "clinguin.ui-menu-bar.lp".
%
% The template requires ui_app and provides three insertion points:
%     menubar_left    - application identity
%     menubar_center
%     menubar_right   - buttons and menus
%
% Options (all optional, write them in ui.lp):
%     menubar_title("My title").
%     menubar_subtitle("My subtitle").          hidden on small screens
%     menubar_icon("My icon").                  Lucide icon name
%     menubar_collapse(icons).                  narrow window: icons only, label as tooltip (default)
%     menubar_collapse(tray).                   narrow window: buttons move into a "..." menu
%     menubar_collapse(wrap).                   narrow window: buttons wrap onto a second row
%     menubar_hide(Id).                         hide a built-in button: browse, select_solution,
%                                               stop_browsing, download, restart, theme
%     show_statements_for_download_and_save("#show p/1.").   atoms kept by "Select solution" and "Download"
%     browse_opt_mode("optN").                  optimization mode used by "Browse"
%
% Add a button:
%     menubar_button(Id, Label, Icon, Operation).
%     menubar_button_variant(Id, "destructive").    optional, default "outline"
%     menubar_button_order(Id, N).                  optional, default 50
% Destructive buttons are grouped on the right, all others on the left.
% Example:
%     menubar_button(clear, "Clear", "Eraser", clear_assumptions) :- _clinguin_assume(_,_).
%
% Own elements in menubar_right need an order: buttons 1-2, tray 50, theme toggle 100.
% The narrow-window breakpoint is @3xl (48rem of the bar's own width).
% ============================================================================


% ============================================================================
% CUSTOMIZATION
%
% Declares the options documented above, so they can be left out in ui.lp.
% ============================================================================

#defined menubar_title/1.
#defined menubar_subtitle/1.
#defined menubar_icon/1.
#defined menubar_hide/1.
#defined menubar_collapse/1.
#defined show_statements_for_download_and_save/1.
#defined browse_opt_mode/1.
#defined menubar_button/4.
#defined menubar_button_variant/2.
#defined menubar_button_order/2.


% ============================================================================
% BUILT-IN BUTTONS
% ============================================================================

menubar_button(select_solution, "Select solution", "MousePointerClick", select) :-
    _clinguin_browsing, not show_statements_for_download_and_save(_).
menubar_button(select_solution, "Select solution", "MousePointerClick", select(S)) :-
    _clinguin_browsing, show_statements_for_download_and_save(S).

menubar_button(download, "Download", "Download", download) :-
    not show_statements_for_download_and_save(_).
menubar_button(download, "Download", "Download", download(S)) :-
    show_statements_for_download_and_save(S).

menubar_button(browse, "Browse",        "Play",        Op) :- not _clinguin_browsing, menubar_browse_op(Op).
menubar_button(browse, "Next solution", "SkipForward", Op) :- _clinguin_browsing, menubar_browse_op(Op).

menubar_button(stop_browsing, "Stop browsing", "Square", stop_browsing) :- _clinguin_browsing.

menubar_button(restart, "Restart", "RotateCcw", restart).

menubar_browse_op(next_solution(O)) :- browse_opt_mode(O).
menubar_browse_op(next_solution)    :- not browse_opt_mode(_).

menubar_button_order(select_solution, 1).
menubar_button_order(download, 2).
menubar_button_order(browse, 3).
menubar_button_order(stop_browsing, 4).
menubar_button_order(restart, 90).

menubar_button_variant(stop_browsing, "destructive").
menubar_button_variant(restart, "destructive").

% Browsing makes no sense while the current choices are unsatisfiable.
menubar_hide(browse;select_solution;stop_browsing) :- _clinguin_unsat.


% ============================================================================
% RESOLVED BUTTONS (defaults applied)
% ============================================================================

menubar_mode(M)     :- menubar_collapse(M).
menubar_mode(icons) :- not menubar_collapse(_).

menubar_shown(A, L, I, Op) :- menubar_button(A, L, I, Op), not menubar_hide(A).
menubar_shown(A) :- menubar_shown(A, _, _, _).

menubar_variant(A, V)         :- menubar_shown(A), menubar_button_variant(A, V).
menubar_variant(A, "outline") :- menubar_shown(A), not menubar_button_variant(A, _).

menubar_order(A, O)  :- menubar_shown(A), menubar_button_order(A, O).
menubar_order(A, 50) :- menubar_shown(A), not menubar_button_order(A, _).

menubar_group(A, danger) :- menubar_variant(A, "destructive").
menubar_group(A, main)   :- menubar_variant(A, V), V != "destructive".

menubar_group_order(main, 1).
menubar_group_order(danger, 2).


% ============================================================================
% STRUCTURE
% ============================================================================

elem(menubar, header, ui_app).
attr(menubar, order, 10).

% Remove "sticky" and "top-0" to let the menu bar scroll with the page.
attr(menubar, class,
    ("sticky";
     "top-0";
     "z-50";
     "w-full";
     "border-b";
     "border-border";
     "bg-background/95";
     "text-foreground";
     "shadow-sm";
     "backdrop-blur";
     "@container/menubar")).

    elem(menubar_inner, div, menubar).
    attr(menubar_inner, class,
        ("mx-auto";
         "flex";
         "flex-wrap";
         "min-h-14";
         "w-full";
         "max-w-screen-2xl";
         "items-center";
         "gap-x-3";
         "gap-y-2";
         "px-4";
         "py-2";
         "sm:px-6")).
    attr(menubar_inner, order, 1).


        % --------------------------------------------------------------------
        % LEFT
        % Icon, title and subtitle.
        % --------------------------------------------------------------------

        elem(menubar_left, div, menubar_inner).
        attr(menubar_left, class,
            ("flex";
             "min-w-0";
             "flex-1";
             "items-center";
             "gap-3")).
        attr(menubar_left, order, 1).

            elem(menubar_title_icon, icon, menubar_left) :-
                menubar_icon(_).
            attr(menubar_title_icon, icon, Icon) :-
                menubar_icon(Icon).
            attr(menubar_title_icon, icon_size, "size-5").
            attr(menubar_title_icon, class, "text-primary").
            attr(menubar_title_icon, order, 1).

            elem(menubar_heading, div, menubar_left).
            attr(menubar_heading, class,
                ("flex";
                 "min-w-0";
                 "flex-col";
                 "leading-tight")).
            attr(menubar_heading, order, 2).

                elem(menubar_title_text, span, menubar_heading):-
                    menubar_title(Title).
                attr(menubar_title_text, text, Title) :-
                    menubar_title(Title).
                attr(menubar_title_text, class,
                    ("truncate";
                     "text-sm";
                     "font-semibold";
                     "sm:text-base")).
                attr(menubar_title_text, order, 1).

                elem(menubar_subtitle_text, span, menubar_heading) :-
                    menubar_subtitle(Subtitle).
                attr(menubar_subtitle_text, text, Subtitle) :-
                    menubar_subtitle(Subtitle).
                attr(menubar_subtitle_text, class,
                    ("hidden";
                     "truncate";
                     "text-xs";
                     "text-muted-foreground";
                     "sm:block")).
                attr(menubar_subtitle_text, order, 2).


        % --------------------------------------------------------------------
        % CENTER
        % --------------------------------------------------------------------

        elem(menubar_center, div, menubar_inner).
        attr(menubar_center, class,
            ("hidden";
             "items-center";
             "justify-center";
             "gap-2";
             "md:flex")).
        attr(menubar_center, order, 2).


        % --------------------------------------------------------------------
        % RIGHT
        % Optional actions followed by the theme toggle.
        % --------------------------------------------------------------------

        elem(menubar_right, div, menubar_inner).
        attr(menubar_right, class,
            ("flex";
             "ml-auto";
             "flex-wrap";
             "items-center";
             "justify-end";
             "gap-2")).
        attr(menubar_right, order, 3).

            elem(menubar_theme, theme_toggle, menubar_right) :-
                not menubar_hide(theme).
            attr(menubar_theme, variant, "ghost").
            attr(menubar_theme, size, "icon-sm").
            attr(menubar_theme, order, 100).

% ============================================================================
% RENDER: BUTTONS
% ============================================================================

elem(menubar_group(G), button_group, menubar_right) :- menubar_group(_, G).
attr(menubar_group(G), order, GO) :- menubar_group(_, G), menubar_group_order(G, GO).
attr(menubar_group(G), class, ("hidden"; "@3xl/menubar:flex")) :-
    menubar_mode(tray), menubar_group(_, G).

elem(menubar_btn(A), button, menubar_group(G)) :- menubar_group(A, G).
attr(menubar_btn(A), order, O)   :- menubar_order(A, O).
attr(menubar_btn(A), variant, V) :- menubar_variant(A, V).
attr(menubar_btn(A), size, "sm") :- menubar_shown(A).
attr(menubar_btn(A), title, L)   :- menubar_shown(A, L, _, _).
when(menubar_btn(A), click, call, Op) :- menubar_shown(A, _, _, Op).

    elem(menubar_btn_icon(A), icon, menubar_btn(A)) :- menubar_shown(A).
    attr(menubar_btn_icon(A), icon, I) :- menubar_shown(A, _, I, _).
    attr(menubar_btn_icon(A), order, 1) :- menubar_shown(A).

    elem(menubar_btn_label(A), span, menubar_btn(A)) :- menubar_shown(A).
    attr(menubar_btn_label(A), text, L) :- menubar_shown(A, L, _, _).
    attr(menubar_btn_label(A), order, 2) :- menubar_shown(A).
    attr(menubar_btn_label(A), class, ("hidden"; "@3xl/menubar:inline")) :-
        menubar_mode(icons), menubar_shown(A).


% ============================================================================
% RENDER: TRAY (tray mode, narrow window only)
% ============================================================================

elem(menubar_tray, dropdown_menu, menubar_right) :- menubar_mode(tray).
attr(menubar_tray, order, 50) :- menubar_mode(tray).

    elem(menubar_tray_trigger, dropdown_menu(trigger), menubar_tray) :- menubar_mode(tray).
    attr(menubar_tray_trigger, title, "More actions") :- menubar_mode(tray).
    attr(menubar_tray_trigger, class,
        ("inline-flex"; "size-8"; "items-center"; "justify-center"; "rounded-md";
         "border"; "bg-background"; "shadow-xs"; "hover:bg-muted";
         "@3xl/menubar:hidden")) :- menubar_mode(tray).

        elem(menubar_tray_trigger_icon, icon, menubar_tray_trigger) :- menubar_mode(tray).
        attr(menubar_tray_trigger_icon, icon, "Ellipsis") :- menubar_mode(tray).

    elem(menubar_tray_content, dropdown_menu(content), menubar_tray) :- menubar_mode(tray).
    attr(menubar_tray_content, align, "end") :- menubar_mode(tray).

        elem(menubar_tray_item(A), dropdown_menu(item), menubar_tray_content) :-
            menubar_mode(tray), menubar_shown(A).
        attr(menubar_tray_item(A), order, GO*100+O) :-
            menubar_mode(tray), menubar_group(A, G), menubar_group_order(G, GO), menubar_order(A, O).
        attr(menubar_tray_item(A), text, L) :-
            menubar_mode(tray), menubar_shown(A, L, _, _).
        when(menubar_tray_item(A), click, call, Op) :-
            menubar_mode(tray), menubar_shown(A, _, _, Op).

            elem(menubar_tray_item_icon(A), icon, menubar_tray_item(A)) :-
                menubar_mode(tray), menubar_shown(A).
            attr(menubar_tray_item_icon(A), icon, I) :-
                menubar_mode(tray), menubar_shown(A, _, I, _).
