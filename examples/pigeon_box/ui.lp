% ============================================================================
% # CLINGUIN UI
%
% 1. Include the templates you want to use. (all included by default)
%    Templates included with "#include "clinguin.<template>.lp".
%    will be replaced by the encodings provided by Clinguin.
% 2. Customize each enabled template with the provided options.
% 	 For further customization, you can copy the template into your project,
% 	 modify it as needed and include it in your project using a normal include.
% 3. Write your application UI below "APPLICATION UI".
% ============================================================================


% ==============================================================================
% ## TEMPLATES
%
% Uncomment the templates you want to use and customize them as needed.
% Further customization can be done in their respective files.
% ==============================================================================

% ### Menu bar
% Sticky menu bar on top of the application with icon and buttons
#include "clinguin.ui-menu-bar.lp".
	% Title shown in the menu bar
	menubar_title("Pigeon Box").

	% Subtitle shown in the menu bar (optional)
	menubar_subtitle("One pigeon per box").

	% Icon shown in the menu bar (optional) lookup options in Lucide Icons documentation: www.lucide.dev/icons
	menubar_icon("Bird").

	% Behaviour on narrow windows (optional): icons (default), tray or wrap
	% menubar_collapse(icons).

	% Show statements for download and save (optional)
	show_statements_for_download_and_save("#show in/2.").

	% Hide specific menu bar elements (optional) All included by default
	% menubar_hide(theme;browse;download;select_solution;restart;stop_browsing).

	% Browse optimization mode (optional)
	% browse_opt_mode("optN"). browse_opt_mode("opt").

	% Add your own button (optional): menubar_button(Id, Label, Icon, Operation).
	menubar_button(clear, "Clear", "Eraser", clear_assumptions) :- _clinguin_assume(_,_).
% ---------------------------------------------------


% ### Messages
% Handles clinguin messages by showing alerts to the user
#include "clinguin.ui-messages.lp".

	% ignore_message_id(download_success;no_optimization;no_more_solutions;no_solution;unsat).
	% ignore_message_type(info;error;warning;success).
% ---------------------------------------------------


% ============================================================================
% FIXED STRUCTURE
%
% The following elements are used by the templates and should not be removed
% or renamed since templates depend on these elements.
% ============================================================================

% DO NOT REMOVE! The root element is the top-level container for the application.
elem(ui_app, div, root).
attr(ui_app, class,
    ("min-h-screen";
     "flex";
     "flex-col";
     "bg-background";
     "text-foreground")).


	% DO NOT REMOVE!  The main content area is where the application content is displayed.
	elem(ui_content, main, ui_app).
	attr(ui_content, class,
		("flex";
		"min-h-0";
		"grow";
		"flex-col")).
	attr(ui_content, order, 100).


% ============================================================================
% APPLICATION UI
%
% Add the elements of your application below and attach top-level content to
% ui_content.
% ============================================================================


% ----------------------------------------------------------------------------
% Derived facts
% ----------------------------------------------------------------------------

assumed(P,B) :- pigeon(P), box(B), _clinguin_assume(in(P,B), true).
locked_pigeon(P) :- assumed(P,_).

% Shown assignments: locked (also during UNSAT), cautious, or browsed.
shown(P,B) :- assumed(P,B).
shown(P,B) :- pigeon(P), box(B), _all(in(P,B)), not _clinguin_unsat.
shown(P,B) :- pigeon(P), box(B), in(P,B), _clinguin_browsing, not _clinguin_unsat.

% Pigeons that can still be put into box B.
available(B,P) :-
    box(B), pigeon(P),
    _any(in(P,B)), not _all(in(P,B)),
    not locked_pigeon(P), not _clinguin_unsat.
has_available(B) :- available(B,_).

empty(B) :- box(B), not shown(_,B), not _clinguin_unsat.

% Statistics.
n_locked(N)     :- N = #count { P : locked_pigeon(P) }.
n_pigeons(N)    :- N = #count { P : pigeon(P) }.
n_boxes_used(N) :- N = #count { B : shown(_,B) }.

all_locked :- n_locked(N), n_pigeons(N), N > 0.

% Solver state.
status(unsat)    :- _clinguin_unsat.
status(browsing) :- _clinguin_browsing, not _clinguin_unsat.
status(complete) :- all_locked, not _clinguin_browsing, not _clinguin_unsat.
status(ready)    :- not all_locked, not _clinguin_browsing, not _clinguin_unsat.


% ----------------------------------------------------------------------------
% Page
% ----------------------------------------------------------------------------

elem(app_page, div, ui_content).
attr(app_page, class,
    ("mx-auto"; "flex"; "w-full"; "max-w-6xl";
     "flex-col"; "gap-5"; "p-4"; "sm:p-6")).


% ----------------------------------------------------------------------------
% Statistics bar
% stat(Key, Icon, Label, Order)
% ----------------------------------------------------------------------------

stat(locked,  "Lock",    "Locked",     1).
stat(pigeons, "Bird",    "Pigeons",    2).
stat(boxes,   "Package", "Boxes used", 3).

stat_number(locked, N)  :- n_locked(N).
stat_number(pigeons, N) :- n_pigeons(N).
stat_number(boxes, N)   :- n_boxes_used(N).

elem(stats_bar, section, app_page).
attr(stats_bar, class, ("grid"; "grid-cols-1"; "gap-3"; "sm:grid-cols-3")).
attr(stats_bar, order, 1).

	elem(stat_card(K), div, stats_bar) :- stat(K,_,_,_).
	attr(stat_card(K), class,
	    ("flex"; "items-center"; "gap-3"; "rounded-lg";
	     "border"; "bg-card"; "p-4")) :- stat(K,_,_,_).
	attr(stat_card(K), order, O) :- stat(K,_,_,O).

		elem(stat_icon(K), icon, stat_card(K)) :- stat(K,_,_,_).
		attr(stat_icon(K), icon, I) :- stat(K,I,_,_).
		attr(stat_icon(K), class, "text-muted-foreground") :- stat(K,_,_,_).
		attr(stat_icon(K), order, 1) :- stat(K,_,_,_).

		elem(stat_info(K), div, stat_card(K)) :- stat(K,_,_,_).
		attr(stat_info(K), class, ("flex"; "flex-col"; "min-w-0")) :- stat(K,_,_,_).
		attr(stat_info(K), order, 2) :- stat(K,_,_,_).

			elem(stat_value(K), span, stat_info(K)) :- stat(K,_,_,_).
			attr(stat_value(K), text, N) :- stat_number(K, N).
			attr(stat_value(K), class, ("text-2xl"; "font-semibold")) :- stat(K,_,_,_).
			attr(stat_value(K), order, 1) :- stat(K,_,_,_).

			elem(stat_label(K), span, stat_info(K)) :- stat(K,_,_,_).
			attr(stat_label(K), text, L) :- stat(K,_,L,_).
			attr(stat_label(K), class, ("text-sm"; "text-muted-foreground")) :- stat(K,_,_,_).
			attr(stat_label(K), order, 2) :- stat(K,_,_,_).


% ----------------------------------------------------------------------------
% Boxes board
% ----------------------------------------------------------------------------

elem(board_section, section, app_page).
attr(board_section, class, ("flex"; "flex-col"; "gap-3")).
attr(board_section, order, 2).

	elem(board_title, h2, board_section).
	attr(board_title, text, "Boxes").
	attr(board_title, class, ("text-lg"; "font-semibold")).
	attr(board_title, order, 1).

	elem(board, div, board_section).
	attr(board, class,
	    ("grid"; "grid-cols-1"; "gap-3";
	     "sm:grid-cols-2"; "lg:grid-cols-3"; "xl:grid-cols-5")).
	attr(board, order, 2).


% ----- Box card

		elem(box_card(B), article, board) :- box(B).
		attr(box_card(B), class,
		    ("flex"; "min-w-0"; "flex-col"; "gap-3";
		     "rounded-lg"; "border"; "bg-card"; "p-3"; "shadow-sm")) :- box(B).
		attr(box_card(B), order, B) :- box(B).

			elem(box_header(B), div, box_card(B)) :- box(B).
			attr(box_header(B), class, ("flex"; "items-center"; "justify-between"; "gap-2")) :- box(B).
			attr(box_header(B), order, 1) :- box(B).

				% Title: icon followed by "Box B" (text renders after children).
				elem(box_title(B), h3, box_header(B)) :- box(B).
				attr(box_title(B), text, @concat("Box ", B)) :- box(B).
				attr(box_title(B), class, ("flex"; "items-center"; "gap-1"; "text-sm"; "font-semibold")) :- box(B).
				attr(box_title(B), order, 1) :- box(B).

					elem(box_icon(B), icon, box_title(B)) :- box(B).
					attr(box_icon(B), icon, "Package") :- box(B).


% ----- Assign pigeon dropdown (only if there are candidates)

				elem(box_dd(B), dropdown_menu, box_header(B)) :- has_available(B).
				attr(box_dd(B), order, 2) :- has_available(B).

					elem(box_dd_trigger(B), dropdown_menu(trigger), box_dd(B)) :- has_available(B).
					attr(box_dd_trigger(B), title, @concat("Assign a pigeon to box ", B)) :- has_available(B).
					attr(box_dd_trigger(B), class,
					    ("inline-flex"; "size-8"; "items-center"; "justify-center";
					     "rounded-full"; "border"; "hover:bg-muted")) :- has_available(B).

						elem(box_dd_icon(B), icon, box_dd_trigger(B)) :- has_available(B).
						attr(box_dd_icon(B), icon, "Plus") :- has_available(B).

						elem(box_dd_a11y(B), span, box_dd_trigger(B)) :- has_available(B).
						attr(box_dd_a11y(B), class, "sr-only") :- has_available(B).
						attr(box_dd_a11y(B), text, @concat("Assign a pigeon to box ", B)) :- has_available(B).

					elem(box_dd_content(B), dropdown_menu(content), box_dd(B)) :- has_available(B).
					attr(box_dd_content(B), class, "w-44") :- has_available(B).

						elem(box_dd_label(B), dropdown_menu(label), box_dd_content(B)) :- has_available(B).
						attr(box_dd_label(B), text, "Assign pigeon") :- has_available(B).
						attr(box_dd_label(B), order, 1) :- has_available(B).

						elem(box_dd_item(B,P), dropdown_menu(item), box_dd_content(B)) :- available(B,P).
						attr(box_dd_item(B,P), text, @concat("Pigeon ", P)) :- available(B,P).
						attr(box_dd_item(B,P), order, P+1) :- available(B,P).
						when(box_dd_item(B,P), click, call, add_assumption(in(P,B), true)) :- available(B,P).


% ----- Pigeons inside a box

			elem(box_pigeons(B), div, box_card(B)) :- box(B).
			attr(box_pigeons(B), class, ("flex"; "min-h-9"; "flex-col"; "gap-1")) :- box(B).
			attr(box_pigeons(B), order, 2) :- box(B).

				% Locked pigeons are buttons (click to remove), the others are display-only.
				elem(chip(B,P), button, box_pigeons(B)) :- assumed(P,B).
				elem(chip(B,P), div, box_pigeons(B))    :- shown(P,B), not assumed(P,B).
				attr(chip(B,P), class,
				    ("flex"; "min-w-0"; "items-center"; "gap-1";
				     "rounded-md"; "px-2"; "py-1"; "text-xs")) :- shown(P,B).
				attr(chip(B,P), class, ("bg-primary"; "text-primary-foreground")) :- assumed(P,B).
				attr(chip(B,P), class, ("bg-accent"; "text-accent-foreground")) :- shown(P,B), not assumed(P,B).
				attr(chip(B,P), order, P) :- shown(P,B).
				attr(chip(B,P), title, @concat("Remove pigeon ", P, " from box ", B)) :- assumed(P,B).
				when(chip(B,P), click, call, remove_assumption(in(P,B))) :- assumed(P,B).

					elem(chip_label(B,P), span, chip(B,P)) :- shown(P,B).
					attr(chip_label(B,P), text, @concat("Pigeon ", P)) :- shown(P,B).
					attr(chip_label(B,P), order, 1) :- shown(P,B).

					elem(chip_remove_icon(B,P), icon, chip(B,P)) :- assumed(P,B).
					attr(chip_remove_icon(B,P), icon, "X") :- assumed(P,B).
					attr(chip_remove_icon(B,P), order, 2) :- assumed(P,B).

				elem(empty_box(B), p, box_pigeons(B)) :- empty(B).
				attr(empty_box(B), text, "No fixed pigeon") :- empty(B).
				attr(empty_box(B), class, ("text-xs"; "text-muted-foreground")) :- empty(B).


% ----------------------------------------------------------------------------
% Status area
% status_text(Status, Title, Description)
% ----------------------------------------------------------------------------

status_text(unsat, "Unsatisfiable",
    "The current assignments contradict the constraints. Remove a locked pigeon or clear assignments.").
status_text(browsing, "Browsing solutions",
    "Showing one valid full assignment. Select it, view the next solution, or stop browsing.").
status_text(complete, "All locked in!",
    "Every pigeon has an explicit box assignment.").
status_text(ready, "Ready",
    "Use the plus button on a box to lock a pigeon, or browse complete solutions.").

elem(status_area, div, app_page).
attr(status_area, class, ("flex"; "flex-col"; "gap-3"; "sm:flex-row"; "sm:items-start")).
attr(status_area, order, 3).

	elem(status_alert, alert, status_area).
	attr(status_alert, class, "flex-1").
	attr(status_alert, order, 1).
	attr(status_alert, variant, "destructive") :- status(unsat).
	attr(status_alert, variant, "default")     :- not status(unsat).

		elem(status_title, alert(title), status_alert).
		attr(status_title, text, T) :- status(S), status_text(S, T, _).
		attr(status_title, order, 1).

		elem(status_description, alert(description), status_alert).
		attr(status_description, text, D) :- status(S), status_text(S, _, D).
		attr(status_description, order, 2).


% ----- Help dialog

	elem(help_dialog, dialog, status_area).
	attr(help_dialog, order, 2).

		elem(help_trigger, dialog(trigger), help_dialog).
		attr(help_trigger, text, "How it works").
		attr(help_trigger, class,
		    ("inline-flex"; "h-8"; "items-center"; "rounded-md"; "border";
		     "bg-background"; "px-3"; "text-sm"; "font-medium"; "shadow-xs"; "hover:bg-muted")).

		elem(help_content, dialog(content), help_dialog).
		attr(help_content, class, "sm:max-w-md").

			elem(help_header, dialog(header), help_content).
			attr(help_header, order, 1).

				elem(help_title, dialog(title), help_header).
				attr(help_title, text, "The pigeonhole principle").
				attr(help_title, order, 1).

				elem(help_description, dialog(description), help_header).
				attr(help_description, text,
				    "There is one more box than pigeons, so a valid assignment exists before additional choices. Each pigeon uses one box, and each box can hold at most one pigeon.").
				attr(help_description, order, 2).

			elem(help_footer, dialog(footer), help_content).
			attr(help_footer, order, 2).

				elem(help_close, dialog(close), help_footer).
				attr(help_close, text, "Got it").
				attr(help_close, class,
				    ("inline-flex"; "h-8"; "items-center"; "rounded-md"; "bg-primary";
				     "px-3"; "text-sm"; "font-medium"; "text-primary-foreground")).
