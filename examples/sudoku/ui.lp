% ============================================================================
% # CLINGUIN UI QUICK START
%
% 1. Include the templates you want to use. (all included by default)
% 2. Customize each enabled template in its own file or just overwrite it here.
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
	menubar_title("Sudoku").

	% Subtitle shown in the menu bar (optional)
	% menubar_subtitle("What this application does as a subtitle").

	% Icon shown in the menu bar (optional) lookup options in Lucide Icons documentation: www.lucide.dev/icons
	menubar_icon("Grid3x3").

	% Show statements for download and save (optional)
	show_statements_for_download_and_save("#show sudoku/3. #show.").

	% Hide specific menu bar elements (optional) All included by default
	% menubar_hide(theme;browse;download;select_solution;clear;restart).
% ---------------------------------------------------


% ### Messages
% Handles clinguin messages by showing alerts to the user
#include "clinguin.ui-messages.lp".

	ignore_message_id(unsat).
	% ignore_message_id(download_success;no_optimization;no_more_solutions;no_solution).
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
%
% ============================================================================


shown_value(X,Y,V) :- initial(X,Y,V).
shown_value(X,Y,V) :- _all(sudoku(X,Y,V)).
shown_value(X,Y,V) :- _clinguin_assume(sudoku(X,Y,V),true).
shown_value(X,Y,V) :- sudoku(X,Y,V), _clinguin_browsing.

forced_value(X,Y,V) :- _all(sudoku(X,Y,V)), not initial(X,Y,V), not _clinguin_assume(sudoku(X,Y,V),true).

elem(main, main, ui_content).
attr(main, class, ("grow";"flex";"items-start";"justify-start";"p-6")).
attr(main, order, 2).

elem(sudoku_grid, div, main).
attr(sudoku_grid, order, 2).
attr(sudoku_grid, class, ("grid";"grid-cols-9";"border-2";"border-foreground/60";"rounded-md";"overflow-hidden";"shadow-sm")).

elem(cell(X,Y), dropdown_menu, sudoku_grid) :- pos(X,Y).

% grid order: row first, then column.
attr(cell(X,Y), order, (Y-1)*9+X) :- pos(X,Y).

elem(cell_trigger(X,Y), dropdown_menu(trigger), cell(X,Y)) :- pos(X,Y).
% attr(cell_trigger(X,Y), class, ("size-10";"sm:size-12";"flex";"items-center";"justify-center";"gap-1";"rounded-none";"border";"border-foreground/30";"text-base";"font-medium";"focus:z-10";"focus:outline-none";"disabled:cursor-default";"disabled:opacity-100")) :- pos(X,Y).
attr(cell_trigger(X,Y), class, ("size-10";"sm:size-12";"flex";"items-center";"justify-center";"border";"border-foreground/30")) :- pos(X,Y).
attr(cell_trigger(X,Y), class, ("border-foreground/30")) :- pos(X,Y), not _clinguin_explanation(sudoku(X,Y,_)).

attr(cell_trigger(X,Y), style, "filter: drop-shadow(0 0 2px #e6000b80)") :- _clinguin_explanation(sudoku(X,Y,_)).
attr(cell_trigger(X,Y), style, "filter: drop-shadow(0 0 2px #e6000b80)") :- _clinguin_explanation(initial(X,Y,_)).

attr(cell_trigger(X,Y), class, "bg-muted/25") :- subgrid(X,Y,S), S\2 == 0.
attr(cell_trigger(X,Y), class, "bg-primary/25") :- subgrid(X,Y,S), S\2 != 0.

attr(cell_trigger(X,Y), disabled, true) :- initial(X,Y,V).
attr(cell_trigger(X,Y), class, ("font-bold";"text-foreground")) :- initial(X,Y,V).

attr(cell_trigger(X,Y), class, "text-muted-foreground/20") :- forced_value(X,Y,V).

attr(cell_trigger(X,Y), class, ("font-semibold";"text-blue-600")) :- _clinguin_assume(sudoku(X,Y,V),true), not initial(X,Y,V), not _clinguin_explanation(sudoku(X,Y,V)).
attr(cell_trigger(X,Y), class, ("font-semibold";"text-destructive")) :- _clinguin_assume(sudoku(X,Y,V),true), not initial(X,Y,V), _clinguin_explanation(sudoku(X,Y,V)).

elem(cell_text(X,Y), span, cell_trigger(X,Y)) :- shown_value(X,Y,V).
attr(cell_text(X,Y), text, V) :- shown_value(X,Y,V).
attr(cell_text(X,Y), order, 1) :- shown_value(X,Y,V).

elem(cell_content(X,Y), dropdown_menu(content), cell(X,Y)) :- pos(X,Y).
attr(cell_content(X,Y), align, "center") :- pos(X,Y).
attr(cell_content(X,Y), class, ("w-24";"min-w-24";"max-h-80")) :- pos(X,Y).

elem(clear_cell(X,Y), dropdown_menu(item), cell_content(X,Y)) :- pos(X,Y).
attr(clear_cell(X,Y), text, "Clear") :- pos(X,Y).
attr(clear_cell(X,Y), variant, "destructive") :- pos(X,Y).
attr(clear_cell(X,Y), disabled, true) :- pos(X,Y), not _clinguin_assume(sudoku(X,Y,_),_).
attr(clear_cell(X,Y), order, 1) :- pos(X,Y).
when(clear_cell(X,Y), click, call, remove_assumption_signature(sudoku(X,Y,any))) :- pos(X,Y).

elem(clear_cell_icon(X,Y), icon, clear_cell(X,Y)) :- pos(X,Y).
attr(clear_cell_icon(X,Y), icon, "Ban") :- pos(X,Y).

elem(cell_separator(X,Y), dropdown_menu(separator), cell_content(X,Y)) :- pos(X,Y).
attr(cell_separator(X,Y), order, 2) :- pos(X,Y).

elem(cell_item(X,Y,V), dropdown_menu(item), cell_content(X,Y)) :- pos(X,Y), val(V).
attr(cell_item(X,Y,V), text, V) :- pos(X,Y), val(V).
attr(cell_item(X,Y,V), order, V+2) :- pos(X,Y), val(V).
attr(cell_item(X,Y,V), class, "text-destructive") :- pos(X,Y), val(V), not _any(sudoku(X,Y,V)).
when(cell_item(X,Y,V), click, call, (add_assumption(sudoku(X,Y,V),true), explain("((initial,3),)"))) :- pos(X,Y), val(V), not _any(sudoku(X,Y,V)).
when(cell_item(X,Y,V), click, call, add_assumption(sudoku(X,Y,V),true)) :- pos(X,Y), val(V), _any(sudoku(X,Y,V)).
