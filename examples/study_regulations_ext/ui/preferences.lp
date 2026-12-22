%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Preference State
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% preference_ui(Preference, Label, Icon, IconClass, Order)
preference_ui(include(hard), "Must include",      "BadgeCheck", "text-emerald-600 dark:text-emerald-400",       1).
preference_ui(include(soft), "Prefer to include", "ThumbsUp",   "text-emerald-600/75 dark:text-emerald-400/75", 2).
preference_ui(exclude(soft), "Prefer to exclude", "ThumbsDown", "text-amber-600 dark:text-amber-400",           3).
preference_ui(exclude(hard), "Must exclude",      "Ban",        "text-destructive",                             4).

active_module_preference(E,P) :- preference_ui(P,_,_,_,_), _clinguin_external(user_preference(P,E),true).

% Hard preferences that would make the program UNSAT (in(E,s): encoding.lp).
% Not judged while the opposite hard preference is active, since it shapes _any/_all.
preference_blocked(E,include(hard),"It does not fit in any semester of the current plan.") :-
    module(E), not _clinguin_unsat, not _any(in(E,s)),
    not active_module_preference(E,exclude(hard)).
preference_blocked(E,exclude(hard),"Unassign it before excluding it.") :-
    assigned_module(E), not active_module_preference(E,include(hard)).
preference_blocked(E,exclude(hard),"Every valid plan contains this module.") :-
    module(E), not _clinguin_unsat, _all(in(E,s)), not assigned_module(E),
    not active_module_preference(E,include(hard)).

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Preference Markers
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% Create an icon at any parent with preference_icon_at/2.
elem(preference_icon(X), icon, X) :- preference_icon_at(X,_).
attr(preference_icon(X), icon, Icon) :- preference_icon_at(X,P), preference_ui(P,_,Icon,_,_).
attr(preference_icon(X), class, Class) :- preference_icon_at(X,P), preference_ui(P,_,_,Class,_).

% Active preference in every module label (module.lp)
module_label_preference(X,P) :- module_label(X,E), active_module_preference(E,P).

elem(preference_marker(X), span, X) :- module_label_preference(X,_).
attr(preference_marker(X), order, 2) :- module_label_preference(X,_).
attr(preference_marker(X), title, Label) :- module_label_preference(X,P), preference_ui(P,Label,_,_,_).
attr(preference_marker(X), class, ("inline-flex"; "shrink-0")) :- module_label_preference(X,_).
preference_icon_at(preference_marker(X),P) :- module_label_preference(X,P).

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Preference Selector
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% Register the preference section in the shared structure from module.lp.
preference_selector(D,E) :- dialog_module(D,E), use_preferences.

% The hint explains a blocked option if there is one
dialog_section(D,preference,"Preference",Reason,4) :-
    preference_selector(D,E), preference_blocked(E,_,Reason).
dialog_section(D,preference,"Preference","\"Must\" is enforced; \"Prefer\" is optimized when browsing.",4) :-
    preference_selector(D,E), not preference_blocked(E,_,_).

dialog_menu_trigger_text(D,preference,"No preference") :- preference_selector(D,E), not active_module_preference(E,_).
dialog_menu_trigger_text(D,preference,Label)
	:- preference_selector(D,E), active_module_preference(E,P), preference_ui(P,Label,_,_,_).
preference_icon_at(dialog_menu_trigger(D,preference),P) :- preference_selector(D,E), active_module_preference(E,P).

% "No preference" plus the four modes
preference_option(none,"No preference",0).
preference_option(P,Label,O) :- preference_ui(P,Label,_,_,O).

elem(module_preference_group(D), dropdown_menu(radio_group), dialog_menu_content(D,preference)) :- preference_selector(D,_).
attr(module_preference_group(D), value, none) :- preference_selector(D,E), not active_module_preference(E,_).
attr(module_preference_group(D), value, P) :- preference_selector(D,E), active_module_preference(E,P).

	elem(module_preference_option(D,P), dropdown_menu(radio_item), module_preference_group(D))
		:- preference_selector(D,_), preference_option(P,_,_).
	attr(module_preference_option(D,P), order, O) :- preference_selector(D,_), preference_option(P,_,O).
	attr(module_preference_option(D,P), text, Label) :- preference_selector(D,_), preference_option(P,Label,_).
	attr(module_preference_option(D,P), value, P) :- preference_selector(D,_), preference_option(P,_,_).
	attr(module_preference_option(D,P), disabled, true) :- preference_selector(D,E), preference_blocked(E,P,_).
	preference_icon_at(module_preference_option(D,P),P) :- preference_selector(D,_), preference_ui(P,_,_,_,_).

	% Clear the active preference, then set the selected one ("none" only clears)
	when(module_preference_option(D,P), click, call, set_external(user_preference(Q,E),false)) :-
		preference_selector(D,E), preference_option(P,_,_), active_module_preference(E,Q), P != Q.
	when(module_preference_option(D,P), click, call, set_external(user_preference(P,E),true)) :-
		preference_selector(D,E), preference_ui(P,_,_,_,_), not active_module_preference(E,P).
