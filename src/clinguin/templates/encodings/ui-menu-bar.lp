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
% Edit "CUSTOMIZATION" below for visual changes.
% Application code in ui.lp can override the default identity with:
%     menubar_title("My title").
%     menubar_subtitle("My subtitle").
%     menubar_icon("My icon").
% Optional elements are available at the end.
% ============================================================================


% ============================================================================
% CUSTOMIZATION
%
% These defaults make the template work without application-specific code.
% Applications should normally use the override facts documented above.
% Comment out a menubar_show/1 fact to hide the corresponding element.
% ============================================================================

#defined menubar_title/1.
#defined menubar_subtitle/1.
#defined menubar_icon/1.
#defined menubar_hide/1.

menubar_title(Title) :- menubar_title(Title).

menubar_subtitle(Subtitle) :- menubar_subtitle(Subtitle).

menubar_icon(Icon) :- menubar_icon(Icon).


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
     "backdrop-blur")).

    elem(menubar_inner, div, menubar).
    attr(menubar_inner, class,
        ("mx-auto";
         "flex";
         "h-14";
         "w-full";
         "max-w-screen-2xl";
         "items-center";
         "gap-3";
         "px-4";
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
             "min-w-0";
             "flex-1";
             "items-center";
             "justify-end";
             "gap-2")).
        attr(menubar_right, order, 3).

            elem(menubar_theme, theme_toggle, menubar_right) :-
                not menubar_hide(theme).
            attr(menubar_theme, variant, "ghost").
            attr(menubar_theme, size, "icon").
            attr(menubar_theme, order, 100).

% ============================================================================
% OPTIONAL ELEMENTS
% ============================================================================


% -----------------------------------------------------------------------------
% SOLVER ACTIONS
% Edit or remove their when/4 atoms as needed.
% -----------------------------------------------------------------------------


elem(menubar_main_buttons, button_group, menubar_right).
attr(menubar_main_buttons, order, 1).
    elem(menubar_next_button, button, menubar_main_buttons):- not menubar_hide(browse).
    attr(menubar_next_button, text, "Browse"):- not _clinguin_browsing.
    attr(menubar_next_button, text, "Next solution"):-_clinguin_browsing.
    attr(menubar_next_button, variant, "outline").
    attr(menubar_next_button, size, "xs").
    attr(menubar_next_button, order, 3).
    when(menubar_next_button, click, call, next_solution).
        elem(menubar_next_button_icon, icon, menubar_next_button).
        attr(menubar_next_button_icon, icon, "Play"):- not _clinguin_browsing.
        attr(menubar_next_button_icon, icon, "SkipForward"):-_clinguin_browsing.

    elem(menubar_download_button, button, menubar_main_buttons):- not menubar_hide(download).
    attr(menubar_download_button, text, "Download").
    attr(menubar_download_button, variant, "outline").
    attr(menubar_download_button, size, "xs").
    attr(menubar_download_button, order, 2).
    when(menubar_download_button, click, call, download):- not show_statements_for_download_and_save(_).
    when(menubar_download_button, click, call, download(S)):- show_statements_for_download_and_save(S).
        elem(menubar_download_button_icon, icon, menubar_download_button).
        attr(menubar_download_button_icon, icon, "Download").


    elem(menubar_select_solution, button, menubar_main_buttons):- not menubar_hide(select_solution), _clinguin_browsing.
    attr(menubar_select_solution, text, "Select solution").
    attr(menubar_select_solution, variant, "outline").
    attr(menubar_select_solution, size, "xs").
    attr(menubar_select_solution, order, 1).
    when(menubar_select_solution, click, call, select):-not show_statements_for_download_and_save(_).
    when(menubar_select_solution, click, call, select(S)):- show_statements_for_download_and_save(S).
        elem(menubar_select_solution_icon, icon, menubar_select_solution).
        attr(menubar_select_solution_icon, icon, "MousePointerClick").

elem(menubar_danger_buttons, button_group, menubar_right).
attr(menubar_danger_buttons, order, 2).

    elem(menubar_clear_button, button, menubar_danger_buttons):- not menubar_hide(clear).
    attr(menubar_clear_button, text, "Clear").
    attr(menubar_clear_button, variant, "destructive").
    attr(menubar_clear_button, size, "xs").
    attr(menubar_clear_button, order, 1).
    when(menubar_clear_button, click, call, clear_assumptions).

        elem(menubar_clear_button_icon, icon, menubar_clear_button).
        attr(menubar_clear_button_icon, icon, "Trash").


    elem(menubar_restart_button, button, menubar_danger_buttons):- not menubar_hide(restart).
    attr(menubar_restart_button, text, "Restart").
    attr(menubar_restart_button, variant, "destructive").
    attr(menubar_restart_button, size, "xs").
    attr(menubar_restart_button, order, 2).
    when(menubar_restart_button, click, call, restart).

        elem(menubar_restart_button_icon, icon, menubar_restart_button).
        attr(menubar_restart_button_icon, icon, "RotateCcw").

    elem(menubar_stop_browsing_button, button, menubar_danger_buttons):- not menubar_hide(stop_browsing), _clinguin_browsing.
    attr(menubar_stop_browsing_button, text, "Stop browsing").
    attr(menubar_stop_browsing_button, variant, "destructive").
    attr(menubar_stop_browsing_button, size, "xs").
    attr(menubar_stop_browsing_button, order, 3).
    when(menubar_stop_browsing_button, click, call, stop_browsing).

        elem(menubar_stop_browsing_button_icon, icon, menubar_stop_browsing_button).
        attr(menubar_stop_browsing_button_icon, icon, "Square").
