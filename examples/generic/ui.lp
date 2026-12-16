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
	% browse_opt_mode("optN").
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

elem(cards, div, ui_content).
attr(cards, class, ("flex"; "flex-wrap"; "justify-center")).

% ----- General card customization
attr(card(X), class, ("mx-auto";"w-full";"max-w-md";"mt-8";"bg-muted/80";"flex")):-elem(card(X), card, _).
attr(card(X), size, sm):-elem(card(X), card, _).
attr(card(header,X), order, 1):-elem(card(header,X), card(header), _).
attr(card(content,X), order, 2):-elem(card(content,X), card(content), _).
attr(card(content,X), class, "flex flex-row flex-wrap flex-1 bg-muted/90 content-start"):-elem(card(content,X), card(content), _).
attr(card(footer,X), order, 3):-elem(card(footer,X), card(footer), _).
attr(card(footer,X), class, "border-t border-border pt-4"):-elem(card(footer,X), card(footer), _).
attr(card(header,X), class, "border-b border-border"):-elem(card(header,X), card(header), _).

attr(card(title,X), order, 1):-elem(card(title,X), card(title), _).
attr(card(title,X), class, "text-lg font-semibold pb-2 uppercase"):-elem(card(title,X), card(title), _).
attr(card(description,X), order, 2):-elem(card(description,X), card(description), _).
attr(card(description,X), class, "flex flex-col"):-elem(card(description,X), card(description), _).
attr(card(actions,X), order, 3):-elem(card(actions,X), card(actions), _).

attr(card(description,X,code), class, "font-mono"):-elem(card(description,X,code), badge, card(description,X)).
attr(card(description,X,code), variant, "outline"):-elem(card(description,X,code), badge, _).
attr(card(description,X,code,Y), class, "font-mono"):-elem(card(description,X,code,Y), badge, card(description,X)).
attr(card(description,X,code,Y), variant, "outline"):-elem(card(description,X,code,Y), badge, _).

attr(card(action,X,btn), size, "xs"):-elem(card(action,X,btn), _,_).
% attr(card(action,X,btn), variant, "destructive"):-elem(card(action,X,btn), _,_).
attr(card(action,X,btn), class, "text-destructive bg-transparent hover:bg-destructive/10"):-elem(card(action,X,btn), _,_).
	elem(card(action,X,btnicon), icon, card(action,X,btn)):-elem(card(action,X,btn), _,_).
	attr(card(action,X,btnicon), icon, "Trash"):-elem(card(action,X,btn), _,_).


		attr(card(footer,X,form), class, ("flex"; "w-full"; "items-center"; "justify-between"; "gap-2")):-elem(card(footer,X,form), _,_).

attr(card(content,X,A), class, "select-none cursor-default"):-elem(card(content,X,A), _, _).


attr(card(files), order, 1).
attr(card(constants), order, 2).
attr(card(optimization), order, 3).
attr(card(assumptions), order, 4).
attr(card(atoms), order, 5).
attr(card(rules), order, 6).
attr(card(model), order, 7).
attr(card(brave), order, 8).
attr(card(cautious), order, 9).
attr(card(externals), order, 10).

% ----- Constants

elem(card(constants), card, cards).

	elem(card(header,constants), card(header), card(constants)).

		elem(card(title,constants), card(title), card(header,constants)).
		attr(card(title,constants), content, "Constants").
		elem(card(description,constants), card(description), card(header,constants)).

			elem(card(description,constants, text), span, card(description,constants)).
			attr(card(description,constants, text), text, "Constant C used in the program with value V.").

			elem(card(description,constants,code), badge, card(description,constants)).
			attr(card(description,constants,code), content, "_clinguin_const(C,V)").


	elem(card(content,constants), card(content), card(constants)).

		elem(card(content,constants,C), badge, card(content,constants)):-_clinguin_const(C,V).
		attr(card(content,constants,C), content, @concat(C,"=",V)):-_clinguin_const(C,V).

	elem(card(footer,constants), card(footer), card(constants)).

		elem(card(footer,constants,form), form, card(footer,constants)).
		when(card(footer,constants,form), submit, call, set_constant(_context_value(constant), _context_value(constant_value))).

			elem(card(footer,constants,form(input)), input, card(footer,constants,form)).
			attr(card(footer,constants,form(input)), order, 1).
			attr(card(footer,constants,form(input)), name, "constant").
			attr(card(footer,constants,form(input)), size, "sm").
			attr(card(footer,constants,form(input)), placeholder, "Constant").
			attr(card(footer,constants,form(input)), required, true).


			elem(card(footer,constants,form(value)), input, card(footer,constants,form)).
			attr(card(footer,constants,form(value)), order, 2).
			attr(card(footer,constants,form(value)), name, "constant_value").
			attr(card(footer,constants,form(value)), size, "sm").
			attr(card(footer,constants,form(value)), placeholder, "Value").
			attr(card(footer,constants,form(value)), required, true).

			elem(card(footer,constants,form(btn)), button, card(footer,constants,form)).
			attr(card(footer,constants,form(btn)), order, 3).
			attr(card(footer,constants,form(btn)), type, "submit").
			attr(card(footer,constants,form(btn)), text, "Set").
			attr(card(footer,constants,form(btn)), size, "sm").
			attr(card(footer,constants,form(btn)), class, "m-1").
			attr(card(footer,constants,form(btn)), variant, "outline").


% ----- Atoms

elem(card(atoms), card, cards).

	elem(card(header,atoms), card(header), card(atoms)).

		elem(card(title,atoms), card(title), card(header,atoms)).
		attr(card(title,atoms), content, "Atoms").
		elem(card(description,atoms), card(description), card(header,atoms)).

			elem(card(description,atoms, text), span, card(description,atoms)).
			attr(card(description,atoms, text), text, "Atoms added into the program. Each new atom triggers a full re-grounding of the program.").

			elem(card(description,atoms,code), badge, card(description,atoms)).
			attr(card(description,atoms,code), content, "_clinguin_atom(A)").

		elem(card(action,atoms), card(action), card(header,atoms)).

			elem(card(action,atoms,btn), button, card(action,atoms)).
			when(card(action,atoms,btn), click, call, clear_atoms).


	elem(card(content,atoms), card(content), card(atoms)).

		elem(card(content,atoms,A), badge, card(content,atoms)):-_clinguin_atom(A).
		attr(card(content,atoms,A), content, A):-_clinguin_atom(A).
		when(card(content,atoms,A), click, call, remove_atom(A)):-_clinguin_atom(A).
		attr(card(content,atoms,A), class, "hover:bg-muted hover:text-muted-foreground"):-_clinguin_atom(A).

	elem(card(footer,atoms), card(footer), card(atoms)).

		elem(card(footer,atoms,form), form, card(footer,atoms)).
		when(card(footer,atoms,form), submit, call, add_atom(_context_value(atom))).

			elem(card(footer,atoms,form(input)), input, card(footer,atoms,form)).
			attr(card(footer,atoms,form(input)), order, 1).
			attr(card(footer,atoms,form(input)), name, "atom").
			attr(card(footer,atoms,form(input)), size, "sm").
			attr(card(footer,atoms,form(input)), required, true).


			elem(card(footer,atoms,form(btn)), button, card(footer,atoms,form)).
			attr(card(footer,atoms,form(btn)), order, 2).
			attr(card(footer,atoms,form(btn)), type, "submit").
			attr(card(footer,atoms,form(btn)), text, "Add").
			attr(card(footer,atoms,form(btn)), size, "sm").
			attr(card(footer,atoms,form(btn)), class, "m-1").
			attr(card(footer,atoms,form(btn)), variant, "outline").

% ----- Rules

elem(card(rules), card, cards).

	elem(card(header,rules), card(header), card(rules)).

		elem(card(title,rules), card(title), card(header,rules)).
		attr(card(title,rules), content, "Rules").
		elem(card(description,rules), card(description), card(header,rules)).

			elem(card(description,rules, text), span, card(description,rules)).
			attr(card(description,rules, text), text, "Rules added into the program with a state S active or inactive").

			elem(card(description,rules,code), badge, card(description,rules)).
			attr(card(description,rules,code), content, "_clinguin_rule(R,S)").

		elem(card(action,rules), card(action), card(header,rules)).

			elem(card(action,rules,btn), button, card(action,rules)).
			when(card(action,rules,btn), click, call, clear_rules).


	elem(card(content,rules), card(content), card(rules)).

		elem(card(content,rules,A), badge, card(content,rules)):-_clinguin_rule(A,S).
		attr(card(content,rules,A), content, A):-_clinguin_rule(A,S).
		when(card(content,rules,A), click, call, deactivate_rule(A)):-_clinguin_rule(A,active).
		when(card(content,rules,A), click, call, activate_rule(A)):-_clinguin_rule(A,inactive).
		attr(card(content,rules,A), variant, "outline"):-_clinguin_rule(A,inactive).
		attr(card(content,rules,A), class, "hover:bg-muted/80 hover:text-muted-foreground"):-_clinguin_rule(A,active).
		attr(card(content,rules,A), class, "hover:bg-primary/80 hover:text-primary-foreground"):-_clinguin_rule(A,inactive).



	elem(card(footer,rules), card(footer), card(rules)).

		elem(card(footer,rules,form), form, card(footer,rules)).
		when(card(footer,rules,form), submit, call, add_rule(_context_value(rule))).

			elem(card(footer,rules,form(input)), input, card(footer,rules,form)).
			attr(card(footer,rules,form(input)), order, 1).
			attr(card(footer,rules,form(input)), name, "rule").
			attr(card(footer,rules,form(input)), size, "sm").
			attr(card(footer,rules,form(input)), required, true).


			elem(card(footer,rules,form(btn)), button, card(footer,rules,form)).
			attr(card(footer,rules,form(btn)), order, 2).
			attr(card(footer,rules,form(btn)), type, "submit").
			attr(card(footer,rules,form(btn)), text, "Add").
			attr(card(footer,rules,form(btn)), size, "sm").
			attr(card(footer,rules,form(btn)), class, "m-1").
			attr(card(footer,rules,form(btn)), variant, "outline").



% ----- Assumptions

elem(card(assumptions), card, cards).

	elem(card(header,assumptions), card(header), card(assumptions)).

		elem(card(title,assumptions), card(title), card(header,assumptions)).
		attr(card(title,assumptions), content, "Assumptions").
		elem(card(description,assumptions), card(description), card(header,assumptions)).

			elem(card(description,assumptions, text), span, card(description,assumptions)).
			attr(card(description,assumptions, text), text, "Assumptions made by the user, they account to integrity constraints. Usually the interactivity of the user is done via assumptions on the atoms that are choices on the program. Where V is the value, either true or false.").

			elem(card(description,assumptions,code), badge, card(description,assumptions)).
			attr(card(description,assumptions,code), content, "_clinguin_assume(A,V)").

		elem(card(action,assumptions), card(action), card(header,assumptions)).

			elem(card(action,assumptions,btn), button, card(action,assumptions)).
			when(card(action,assumptions,btn), click, call, clear_assumptions).


	elem(card(content,assumptions), card(content), card(assumptions)).

		elem(card(content,assumptions,A), badge, card(content,assumptions)):-_clinguin_assume(A,_).
		attr(card(content,assumptions,A), content, A):-_clinguin_assume(A,_).
		when(card(content,assumptions,A), click, call, remove_assumption(A)):-_clinguin_assume(A,_).
		attr(card(content,assumptions,A), class, "hover:bg-muted hover:text-muted-foreground"):-_clinguin_assume(A,_).
		attr(card(content,assumptions,A), variant, destructive):-_clinguin_assume(A,false).

	elem(card(footer,assumptions), card(footer), card(assumptions)).

		elem(card(footer,assumptions,form), form, card(footer,assumptions)).
		when(card(footer,assumptions,form), submit, call, add_assumption(_context_value(assumption),_context_value(assumption_value,true))).

			elem(card(footer,assumptions,switch), switch, card(footer,assumptions,form)).
			attr(card(footer,assumptions,switch), checked, true).
			when(card(footer,assumptions,switch), click, context, (assumption_value,false)).



			elem(card(footer,assumptions,dd), select, card(footer,assumptions,form)).
			attr(card(footer,assumptions,dd), type, single).
			attr(card(footer,assumptions,dd), required, true).
			attr(card(footer,assumptions,dd), size, sm).

				elem(card(footer,assumptions,dd_trigger), select(trigger), card(footer,assumptions,dd)).
				attr(card(footer,assumptions,dd_trigger), text, "Select").
				attr(card(footer,assumptions,dd_trigger), class, "w-[200px]").

				elem(card(footer,assumptions,dd_content), select(content), card(footer,assumptions,dd)).

					elem(card(footer,assumptions,dd_item(A)), select(item), card(footer,assumptions,dd_content)):-_any(A), not _all(A).
					attr(card(footer,assumptions,dd_item(A)), text, A):-_any(A), not _all(A).
					attr(card(footer,assumptions,dd_item(A)), value, A):-_any(A), not _all(A).
					when(card(footer,assumptions,dd_item(A)), click, update, (card(footer,assumptions,dd_trigger), text, A)):-_any(A), not _all(A).
					when(card(footer,assumptions,dd_item(A)), click, context, (assumption,A)):-_any(A), not _all(A).



			elem(card(footer,assumptions,form(btn)), button, card(footer,assumptions,form)).
			attr(card(footer,assumptions,form(btn)), order, 2).
			attr(card(footer,assumptions,form(btn)), type, "submit").
			attr(card(footer,assumptions,form(btn)), text, "Add").
			attr(card(footer,assumptions,form(btn)), size, "sm").
			attr(card(footer,assumptions,form(btn)), class, "m-1").
			attr(card(footer,assumptions,form(btn)), variant, "outline").



% ----- Externals

elem(card(externals), card, cards).

	elem(card(header,externals), card(header), card(externals)).

		elem(card(title,externals), card(title), card(header,externals)).
		attr(card(title,externals), content, "Externals").
		elem(card(description,externals), card(description), card(header,externals)).

			elem(card(description,externals, text), span, card(description,externals)).
			attr(card(description,externals, text), text, "Externals found in the program which can be set by the user, where value V is true, false, free, or released").

			elem(card(description,externals,code), badge, card(description,externals)).
			attr(card(description,externals,code), content, "_clinguin_external(A,V)").


	elem(card(content,externals), card(content), card(externals)).

		elem(card(content,externals,A), badge, card(content,externals)):-_clinguin_external(A,V).
		attr(card(content,externals,A), content, A):-_clinguin_external(A,V).
		when(card(content,externals,A), click, call, set_external(A,false)):-_clinguin_external(A,true).
		when(card(content,externals,A), click, call, set_external(A,true)):-_clinguin_external(A,false).
		attr(card(content,externals,A), variant, "outline"):-_clinguin_external(A,false).
		attr(card(content,externals,A), class, "hover:bg-muted hover:text-muted-foreground "):-_clinguin_external(A,true).
		attr(card(content,externals,A), class, "hover:bg-primary/80 hover:text-primary-foreground "):-_clinguin_external(A,false).



% ----- Files

elem(card(files), card, cards).

	elem(card(header,files), card(header), card(files)).

		elem(card(title,files), card(title), card(header,files)).
		attr(card(title,files), content, "Files").
		elem(card(description,files), card(description), card(header,files)).

			elem(card(description,files, text), span, card(description,files)).
			attr(card(description,files, text), text, "Domain file F is present.").


			elem(card(description,files,code,active), badge, card(description,files)).
			attr(card(description,files,code,active), content, "_clinguin_file(F,active)").

			elem(card(description,files,code,optional), badge, card(description,files)).
			attr(card(description,files,code,optional), content, "_clinguin_file(F,optional)").

			elem(card(description,files,code), badge, card(description,files)).
			attr(card(description,files,code), content, "_clinguin_file(F)").
		% elem(card(action,files), card(action), card(header,files)).

		% 	elem(card(action,files,btn), button, card(action,files)).
		% 	when(card(action,files,btn), click, call, clear_files).


	elem(card(content,files), card(content), card(files)).

		elem(card(content,files,F), badge, card(content,files)):-_clinguin_file(F,S), not _clinguin_file_content(F,_).
		elem(card(content,files,F), badge, file_hover_card_trigger(F)):-_clinguin_file(F,S), _clinguin_file_content(F,_).
		attr(card(content,files,F), content, F):-_clinguin_file(F,S).
		when(card(content,files,F), click, call, deactivate_file(F)):-_clinguin_file(F,active), _clinguin_file(F,optional).
		when(card(content,files,F), click, call, activate_file(F)):- _clinguin_file(F), not _clinguin_file(F,active), _clinguin_file(F,optional).
		attr(card(content,files,F), variant, "outline"):-_clinguin_file(F), not _clinguin_file(F,active).
		attr(card(content,files,F), class, "hover:bg-muted hover:text-muted-foreground "):-_clinguin_file(F,optional), _clinguin_file(F,active).
		attr(card(content,files,F), class, "hover:bg-primary/80 hover:text-primary-foreground "):-_clinguin_file(F,optional), not _clinguin_file(F,active).


		elem(file_hover_card(F), hover_card, card(content,files)) :- _clinguin_file_content(F, _).
		attr(file_hover_card(F), class, "w-80") :- _clinguin_file_content(F, _).

			elem(file_hover_card_trigger(F), hover_card(trigger), file_hover_card(F)) :- _clinguin_file_content(F, _).

			elem(file_hover_card_content(F), hover_card(content), file_hover_card(F)) :- _clinguin_file_content(F, _).

				elem(file_content(F), code_block, file_hover_card_content(F)) :- _clinguin_file_content(F, _).
				attr(file_content(F), text, Content) :- _clinguin_file_content(F, Content).
				attr(file_content(F), class, ("whitespace-pre-line";"font-mono";"text-xs";"bg-muted";"rounded";"p-2")) :- _clinguin_file_content(F, _).
				attr(file_content(F), order, 2) :- _clinguin_file_content(F, _).


	elem(card(footer,files), card(footer), card(files)).

		elem(card(footer,files,form), form, card(footer,files)).
		when(card(footer,files,form), submit, call, activate_file(_context_value(file))).

			elem(card(footer,files,form(input)), input, card(footer,files,form)).
			attr(card(footer,files,form(input)), order, 1).
			attr(card(footer,files,form(input)), type, file).
			attr(card(footer,files,form(input)), name, "file").
			attr(card(footer,files,form(input)), size, "sm").
			attr(card(footer,files,form(input)), accept, ".lp").
			attr(card(footer,files,form(input)), required, true).


			elem(card(footer,files,form(btn)), button, card(footer,files,form)).
			attr(card(footer,files,form(btn)), order, 2).
			attr(card(footer,files,form(btn)), type, "submit").
			attr(card(footer,files,form(btn)), text, "Load and Activate").
			attr(card(footer,files,form(btn)), size, "sm").
			attr(card(footer,files,form(btn)), class, "m-1").
			attr(card(footer,files,form(btn)), variant, "outline").



% ----- Model

elem(card(model), card, cards).

	elem(card(header,model), card(header), card(model)).

		elem(card(title,model), card(title), card(header,model)).
		attr(card(title,model), content, "Model").
		elem(card(description,model), card(description), card(header,model)).

			elem(card(description,model, text), span, card(description,model)).
			attr(card(description,model, text), text, "Atoms present in the current model.").

			elem(card(description,model,code), badge, card(description,model)).
			attr(card(description,model,code), content, "_clinguin_model(A)").
			attr(card(description,model,code), content, "A").


	elem(card(content,model), card(content), card(model)).

		elem(card(content,model,A), badge, card(content,model)):-_clinguin_model(A).
		elem(card(content,model,A), badge, file_hover_card_trigger(A)):-_clinguin_model(A).
		attr(card(content,model,A), content, A):-_clinguin_model(A).
		attr(card(content,model,A), variant, outline):-_clinguin_model(A), not _all(A).


% ----- Brave

elem(card(brave), card, cards).

	elem(card(header,brave), card(header), card(brave)).

		elem(card(title,brave), card(title), card(header,brave)).
		attr(card(title,brave), content, "Brave").
		elem(card(description,brave), card(description), card(header,brave)).

			elem(card(description,brave, text), span, card(description,brave)).
			attr(card(description,brave, text), text, "Atoms present some model. This are called brave consequences and is the union of all answer sets.").

			elem(card(description,brave,code), badge, card(description,brave)).
			attr(card(description,brave,code), content, "_any(A)").


	elem(card(content,brave), card(content), card(brave)).

		elem(card(content,brave,A), badge, card(content,brave)):-_any(A).
		elem(card(content,brave,A), badge, file_hover_card_trigger(A)):-_any(A).
		attr(card(content,brave,A), content, A):-_any(A).
		attr(card(content,brave,A), variant, outline):-_any(A).
		attr(card(content,(brave;cautious;model),A), class, "border-primary border-dotted"):- _clinguin_model(A).
		attr(card(content,(brave;cautious;model),A), variant, outline):- _any(A), not _all(A).


% ----- Cautious

elem(card(cautious), card, cards).

	elem(card(header,cautious), card(header), card(cautious)).

		elem(card(title,cautious), card(title), card(header,cautious)).
		attr(card(title,cautious), content, "Cautious").
		elem(card(description,cautious), card(description), card(header,cautious)).

			elem(card(description,cautious, text), span, card(description,cautious)).
			attr(card(description,cautious, text), text, "Atoms present all models. This are called cautious consequences and is the intersection of all answer sets.").

			elem(card(description,cautious,code), badge, card(description,cautious)).
			attr(card(description,cautious,code), content, "_all(A)").


	elem(card(content,cautious), card(content), card(cautious)).

		elem(card(content,cautious,A), badge, card(content,cautious)):-_all(A).
		elem(card(content,cautious,A), badge, file_hover_card_trigger(A)):-_all(A).
		attr(card(content,cautious,A), content, A):-_all(A).

% ----- Optimization

elem(card(optimization), card, cards).

	elem(card(header,optimization), card(header), card(optimization)).

		elem(card(title,optimization), card(title), card(header,optimization)).
		attr(card(title,optimization), content, "Optimization").
		elem(card(description,optimization), card(description), card(header,optimization)).

			elem(card(description,optimization, text), span, card(description,optimization)).
			attr(card(description,optimization, text), text, "Information on the optimization. Indicating if the model is optimal, if it is optimizing and what is the cost.").

			elem(card(description,optimization,code,optimal), badge, card(description,optimization)).
			attr(card(description,optimization,code,optimal), content, "_clinguin_optimal").
			elem(card(description,optimization,code,optimizing), badge, card(description,optimization)).
			attr(card(description,optimization,code,optimizing), content, "_clinguin_optimizing").

			elem(card(description,optimization,code,costtuple), badge, card(description,optimization)).
			attr(card(description,optimization,code,costtuple), content, "_clinguin_cost((C1,..Cn))").
			elem(card(description,optimization,code,costindex), badge, card(description,optimization)).
			attr(card(description,optimization,code,costindex), content, "_clinguin_cost(i,Ci)").


			attr(card(description,optimization,code), content, "A").


	elem(card(content,optimization), card(content), card(optimization)).

		elem(card(content,optimization,optimal), badge, card(content,optimization)):-_clinguin_optimal.
		attr(card(content,optimization,optimal), content, "Optimal"):-_clinguin_optimal.

			elem(card(content,optimization,optimal,icon), icon, card(content,optimization,optimal)).
			attr(card(content,optimization,optimal,icon), icon, "Trophy").

		elem(card(content,optimization,optimizing), badge, card(content,optimization)):-_clinguin_optimizing.
		attr(card(content,optimization,optimizing), content, "Optimizing"):-_clinguin_optimizing.

			elem(card(content,optimization,optimizing,icon), icon, card(content,optimization,optimizing)).
			attr(card(content,optimization,optimizing,icon), icon, "Loader").

		elem(card(content,optimization,costtuple), badge, card(content,optimization)):-_clinguin_cost(T).
		attr(card(content,optimization,costtuple), content, T ):-_clinguin_cost(T).

			elem(card(content,optimization,costtuple,icon), icon, card(content,optimization,costtuple)).
			attr(card(content,optimization,costtuple,icon), icon, "Brackets").

		elem(card(content,optimization,costindex), badge, card(content,optimization)):-_clinguin_cost(I,Ci).
		attr(card(content,optimization,costindex), content, (I,Ci)):-_clinguin_cost(I,Ci).
			elem(card(content,optimization,costindex,icon), icon, card(content,optimization,costindex)).
			attr(card(content,optimization,costindex,icon), icon, "List").





% elem(logo, img, menubar_inner).
% attr(logo, src, "/assets/potassco-icon.svg").
% attr(logo, alt, "Potassco").
% attr(logo, class, ("h-8"; "w-auto")).
% attr(logo, loading, "lazy").
% attr(logo, decoding, "async").

