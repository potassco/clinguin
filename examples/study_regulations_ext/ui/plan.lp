%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Semesters
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

semester(I) :- _clinguin_const("n",N), I = 1..N.

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Modules
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

module(E) :- module_program(_,_,E,_,_).

% Released from semester I to be moved (move.lp): its assumption is removed for now,
% so _any shows where it can go
moving_module(E,I) :- module(E), semester(I), _clinguin_context(moving(E),I).

% Fixed by the user, including while being moved
assigned_module(E) :- module(E), _clinguin_assume(in(E,s(_)),true).
assigned_module(E) :- moving_module(E,_).

% Where a module is shown and why:
% assigned by the user (kept on UNSAT), being moved, required in every plan, or suggested by the browsed plan
module_placement(E,I,assigned)  :- module(E), semester(I), _clinguin_assume(in(E,s(I)),true).
module_placement(E,I,moving)    :- moving_module(E,I).
module_placement(E,I,required)  :- module(E), semester(I), _all(in(E,s(I))), not assigned_module(E).
module_placement(E,I,suggested) :- module(E), semester(I), _clinguin_browsing, not _clinguin_unsat,
                                   in(E,s(I)), not _all(in(E,s(I))), not assigned_module(E).

displayed_module(E,I) :- module_placement(E,I,_).
planned_module(E) :- displayed_module(E,_).

% Possible in a semester but not fixed there yet
module_addable_to_semester(E,I) :- module(E), semester(I), _any(in(E,s(I))), not _all(in(E,s(I))),
                                   not assigned_module(E).

% Alphabetical position by name
module_rank(E,R) :-
    module_program(_,Name,E,_,_),
    R = #count{ E2 : module_program(_,Name2,E2,_,_), (Name2,E2) < (Name,E) }.
