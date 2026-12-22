%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Module Groups
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

module_group(S,Name,Order) :- set_name(S,Name,Order).
module_group_member(E,S) :- module_group(S,_,_), in(E,S).
module_group_size(S,N) :- module_group(S,_,_), N = #count{ E : module_group_member(E,S) }.

% The group containing every module ("All Modules")
overall_module_group(S) :- module_group_size(S,N), N = #count{ E : module(E) }.

% Each module belongs to one primary group: the smallest one containing it
smaller_module_group(T,S) :-
    module_group_size(S,N), module_group(S,_,O),
    module_group_size(T,M), module_group(T,_,P),
    (M,P) < (N,O).

primary_module_group_member(E,S) :-
    module_group_member(E,S),
    not module_group_member(E,T) : smaller_module_group(T,S).

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Credits
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

group_credits(S,Total) :- module_group(S,_,_),
    Total = #sum{ C,E : module_group_member(E,S), planned_module(E), map(c,E,C) }.

% Lower bound only: plans above the upper bound are UNSAT and never offered
group_target(S,L) :- module_group(S,_,_), map(l,S,L).

group_status(S,missing) :- group_credits(S,C), group_target(S,L), C < L.
group_status(S,met)     :- group_credits(S,C), group_target(S,L), C >= L.

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Credit Progress
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% Create one with credit_progress_at(Parent,Group,Order).
% status_ui(Status, TextClass, ProgressClass)
status_ui(missing, "text-muted-foreground", "is-missing").
status_ui(met, "text-emerald-600 dark:text-emerald-400", "is-met").

elem(credit_progress(X), div, X) :- credit_progress_at(X,_,_).
attr(credit_progress(X), order, O) :- credit_progress_at(X,_,O).
attr(credit_progress(X), class, ("flex"; "w-full"; "flex-wrap"; "items-baseline"; "justify-between"; "gap-x-3"; "gap-y-1.5"; "text-xs"))
	:- credit_progress_at(X,_,_).

credit_progress_state(X,S,St) :- credit_progress_at(X,S,_), group_status(S,St).

% Missing credits as text, a check icon once the target is met
elem(credit_progress_status(X), span, credit_progress(X)) :- credit_progress_state(X,_,missing).
attr(credit_progress_status(X), order, 1) :- credit_progress_state(X,_,missing).
attr(credit_progress_status(X), text, @format("{} ECTS missing", L-C)) :- credit_progress_state(X,S,missing), group_credits(S,C), group_target(S,L).
attr(credit_progress_status(X), class, C) :- credit_progress_state(X,_,missing), status_ui(missing,C,_).

elem(credit_progress_value(X), span, credit_progress(X)) :- credit_progress_at(X,_,_).
attr(credit_progress_value(X), order, 2) :- credit_progress_at(X,_,_).
attr(credit_progress_value(X), text, @format("{} / {} ECTS", C, L)) :- credit_progress_at(X,S,_), group_credits(S,C), group_target(S,L).
attr(credit_progress_value(X), class, ("ml-auto"; "inline-flex"; "items-center"; "gap-1"; "tabular-nums")) :- credit_progress_at(X,_,_).

	elem(credit_progress_check(X), icon, credit_progress_value(X)) :- credit_progress_state(X,_,met).
	attr(credit_progress_check(X), icon, "CircleCheck") :- credit_progress_state(X,_,met).
	attr(credit_progress_check(X), icon_size, "size-3.5") :- credit_progress_state(X,_,met).
	attr(credit_progress_check(X), class, C) :- credit_progress_state(X,_,met), status_ui(met,C,_).

	elem(credit_progress_bar(X), progress, credit_progress(X)) :- credit_progress_at(X,_,_).
	attr(credit_progress_bar(X), order, 3) :- credit_progress_at(X,_,_).
	attr(credit_progress_bar(X), value, C) :- credit_progress_at(X,S,_), group_credits(S,C).
	attr(credit_progress_bar(X), max, L) :- credit_progress_at(X,S,_), group_target(S,L).
	attr(credit_progress_bar(X), "aria-label", @format("{} credit progress", Name)) :-
		credit_progress_at(X,S,_), module_group(S,Name,_).
	attr(credit_progress_bar(X), class,
		("credit-progress"; "basis-full")) :- credit_progress_at(X,_,_).
	attr(credit_progress_bar(X), class, C) :- credit_progress_state(X,_,St), status_ui(St,_,C).
