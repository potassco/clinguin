% ============================================================================
% # CLINGUIN UI QUICK START
%
% 1. Include the templates you want to use. (all included by default)
% 2. Customize each enabled template (starting with ) with its respective options.
% If you want further customization, you can copy the template in your project and modify it as needed.
% Then you includ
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
	menubar_title("Generic UI").
	menubar_subtitle("A UI for any encoding").
	menubar_icon("Menu").
% ---------------------------------------------------


% ### Messages
% Handles clinguin messages by showing alerts to the user
#include "clinguin.ui-messages.lp".
	% ignore_message_id(download_success;no_optimization;no_more_solutions;no_solution).
	% ignore_message_type(info;error;warning;success).
% ---------------------------------------------------

% ### Dev Tools
#include "clinguin.ui-dev.lp".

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

#script(python)
from clingo.symbol import String, Function, Number
def signature_name(s):
    return Function(s.name,[])
def signature_arity(s):
    return Number(len(s.arguments))
#end.

% #include "ui-table.lp".

attr(card(X), class, ("mx-auto";"w-full";"max-w-xs";"m-2";"bg-muted";"flex")):-elem(card(X), card, _).
attr(card(X), size, sm):-elem(card(X), card, _).
attr(card(header,X), order, 1):-elem(card(header,X), card(header), _).
attr(card(content,X), order, 2):-elem(card(content,X), card(content), _).
% elem(card(separator,X), separator, P):-elem(card(footer,X), card(footer), P).
% attr(card(separator,X), order, 3):-elem(card(footer,X), card(footer), P).
% attr(card(separator,X), class, "border"):-elem(card(footer,X), card(footer), P).
attr(card(footer,X), order, 3):-elem(card(footer,X), card(footer), _).
attr(card(footer,X), class, "border-t border-border pt-4"):-elem(card(footer,X), card(footer), _).


attr(card(title,X), order, 1):-elem(card(title,X), card(title), _).
attr(card(description,X), order, 2):-elem(card(description,X), card(description), _).
attr(card(actions,X), order, 3):-elem(card(actions,X), card(actions), _).

attr(card(description,X,code), class, "font-mono"):-elem(card(description,X,code), badge, card(description,X)).



elem(card(atoms), card, ui_content).

	elem(card(header,atoms), card(header), card(atoms)).

		elem(card(title,atoms), card(title), card(header,atoms)).
		attr(card(title,atoms), content, "Atoms").
		elem(card(description,atoms), card(description), card(header,atoms)).
		attr(card(description,atoms), content, "Atoms added into the program. Each new atom triggers a full re-grounding of the program.").

			elem(card(description,atoms,code), badge, card(description,atoms)).
			attr(card(description,atoms,code), content, "_clinguin_atom(A)").


		% elem(card(action,atoms), card(action), card(header,atoms)).

	elem(card(content,atoms), card(content), card(atoms)).

		elem(card(content,atoms,A), badge, card(content,atoms)):-_clinguin_atom(A).
		attr(card(content,atoms,A), content, A):-_clinguin_atom(A).

	elem(card(footer,atoms), card(footer), card(atoms)).

		elem(card(footer,atoms,form), form, card(footer,atoms)).
		attr(card(footer,atoms,form), class, ("flex"; "items-center"; "gap-2")).
		when(card(footer,atoms,form), submit, call, add_atom(_context_value(atom,symbol))).

			elem(card(footer,atoms,form(input)), input, card(footer,atoms,form)).
			attr(card(footer,atoms,form(input)), order, 1).
			attr(card(footer,atoms,form(input)), type, "symbol").
			attr(card(footer,atoms,form(input)), name, "atom").
			attr(card(footer,atoms,form(input)), size, "sm").
			attr(card(footer,atoms,form(input)), required, true).


			elem(card(footer,atoms,form(btn)), button, card(footer,atoms,form)).
			attr(card(footer,atoms,form(btn)), order, 2).
			attr(card(footer,atoms,form(btn)), type, "submit").
			attr(card(footer,atoms,form(btn)), text, "Add Atom").
			attr(card(footer,atoms,form(btn)), size, "sm").
			attr(card(footer,atoms,form(btn)), class, "m-1").
			attr(card(footer,atoms,form(btn)), variant, "outline").



% elem(logo, img, menubar_inner).
% attr(logo, src, "/assets/potassco-icon.svg").
% attr(logo, alt, "Potassco").
% attr(logo, class, ("h-8"; "w-auto")).
% attr(logo, loading, "lazy").
% attr(logo, decoding, "async").

