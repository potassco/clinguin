%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Drag and Drop
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% Suggested modules: assign, where the assign menu would allow it
when(displayed_module_row(I,E), drop(semester_container(J)), call, add_assumption(in(E,s(J)),true)) :-
    module_placement(E,I,suggested), module_addable_to_semester(E,J).

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Moving Assigned Modules
% "Move" releases the module (moving_module/2 in plan.lp).
% _any shows the semesters where a valid plan exists.
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% Row buttons (module_row_action/6 in semesters.lp)
module_row_action(I, E, move, "Lock", "Move to another semester", remove_assumption(in(E,s(I)))) :- module_placement(E,I,assigned).
when(module_row_button(I, E, move), click, context, (moving(E),I)) :- module_placement(E,I,assigned).
module_row_action(I, E, cancel, "Undo2", "Cancel move", add_assumption(in(E,s(I)), true)) :- moving_module(E,I).
module_row_hover_icon(move, "LockOpen").

% Drop only where a valid plan exists
when(displayed_module_row(I,E), drop(semester_container(J)), call, add_assumption(in(E,s(J)),true)) :-
    moving_module(E,I), _any(in(E,s(J))).

attr(semester_container(J), class, ("ring-2"; "ring-primary/40")) :- moving_module(E,_), _any(in(E,s(J))).
attr(semester_container(J), class, "opacity-50") :- moving_module(E,_), semester(J), not _any(in(E,s(J))).

% Context only lives for one call: any other action first puts the module back
moving_drop(displayed_module_row(I,E), drop(semester_container(J))) :- moving_module(E,I), semester(J).
when(X, Ev, call, add_assumption(in(E,s(I)),true)) :-
    moving_module(E,I), when(X, Ev, call, _), not moving_drop(X,Ev).
