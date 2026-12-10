ds_state_input(brave,"Brave Consequences","Atoms in some model").
ds_state_input_elem(brave,_any(P)):- _any(P).

ds_state_input(cautious,"Cautious Consequences","Atoms in all models").
ds_state_input_elem(cautious,_all(P)):- _all(P).

ds_state_input(brave_optimal,"Optimal Brave Consequences","Atoms in some optimal model").
ds_state_input_elem(brave_optimal,_any_opt(P)):- _any_opt(P).

ds_state_input(cautious_optimal,"Optimal Cautious Consequences","Atoms in all optimal models").
ds_state_input_elem(cautious_optimal,_all_opt(P)):- _all_opt(P).

ds_state_input(model,"Current Model","Atoms in the current model, also provided as untagged facts").
ds_state_input_elem(model,P):- _clinguin_model(P).

ds_state_input(context,"Client Context","Keys and values submitted by the client").
ds_state_input_elem(context,_clinguin_context(K,V)):- _clinguin_context(K,V).

ds_state_input(files,"Files","Uploaded files, their contents, and currently active files").
ds_state_input_elem(files,_clinguin_optional_file(F)):- _clinguin_optional_file(F).
ds_state_input_elem(files,_clinguin_active_file(F)):- _clinguin_active_file(F).
ds_state_input_elem(files,_clinguin_file_content(F,C)):- _clinguin_file_content(F,C).

ds_state_input(constants,"Constants","Command-line constants used by the domain encoding").
ds_state_input_elem(constants,_clinguin_const(K,V)):- _clinguin_const(K,V).

ds_state_input(browsing,"Browsing State","Present while browsing solutions").
ds_state_input_elem(browsing,_clinguin_browsing):- _clinguin_browsing.

ds_state_input(optimization,"Optimization","Current model costs and optimality flags").
ds_state_input_elem(optimization,_clinguin_cost(C)):- _clinguin_cost(C).
ds_state_input_elem(optimization,_clinguin_cost(I,C)):- _clinguin_cost(I,C).
ds_state_input_elem(optimization,_clinguin_optimal):- _clinguin_optimal.
ds_state_input_elem(optimization,_clinguin_optimizing):- _clinguin_optimizing.

ds_state_input(unsat,"Unsatisfiability","Present when the domain problem is unsatisfiable").
ds_state_input_elem(unsat,_clinguin_unsat):- _clinguin_unsat.

ds_state_input(assumptions,"Assumptions","Atoms assumed true or false").
ds_state_input_elem(assumptions,_clinguin_assume(P,V)):- _clinguin_assume(P,V).

ds_state_input(externals,"External Atoms","External atoms set true, false, or released").
ds_state_input_elem(externals,_clinguin_external(P,V)):- _clinguin_external(P,V).

ds_state_input(atoms,"Added Atoms","Atoms added through backend operations").
ds_state_input_elem(atoms,_clinguin_atom(P)):- _clinguin_atom(P).

ds_state_input(rules,"Added rules","Rules added interactively and if they are active or inactive").
ds_state_input_elem(rules,_clinguin_rule(R,V)):- _clinguin_rule(R,V).

ds_state_input(explanation,"Explanations","Explanation using Unsat Core Minimization for assumed atoms and given signature").
ds_state_input_elem(explanation,_clinguin_explanation(P)):- _clinguin_explanation(P).
ds_state_input_elem(explanation,_clinguin_explanation):- _clinguin_explanation.

ds_state_input(messages,"Messages","Backend messages with ID, type, title, and content").
ds_state_input_elem(messages,_clinguin_message(I,T,H,C)):- _clinguin_message(I,T,H,C).

elem(dev_drawer, drawer, menubar_right).
attr(dev_drawer, direction, right).

    elem(dev_drawer_trigger, drawer(trigger), dev_drawer).

        elem(dev_drawer_trigger_button, button, dev_drawer_trigger).
        attr(dev_drawer_trigger_button, content, "Dev").
        attr(dev_drawer_trigger_button, size, "xs").
        attr(dev_drawer_trigger_button, variant, outline).

            elem(dev_drawer_trigger_button_icon, icon, dev_drawer_trigger_button).
            attr(dev_drawer_trigger_button_icon, icon, "Code").
            attr(dev_drawer_trigger_button_icon, size, "xs").

    elem(dev_drawer_content, drawer(content), dev_drawer).
    attr(dev_drawer_content, class,
        ("min-h-0"; "border-border"; "data-[vaul-drawer-direction=right]:sm:max-w-xl")).

        elem(dev_drawer_header, drawer(header), dev_drawer_content).
        attr(dev_drawer_header, order, 1).

        elem(dev_drawer_title, drawer(title), dev_drawer_header).
        attr(dev_drawer_title, content, "Developer tools").
        attr(dev_drawer_title, class, "text-lg").
        attr(dev_drawer_title, order, 1).

        elem(dev_drawer_description, drawer(description), dev_drawer_header).
        attr(dev_drawer_description, content, "Domain state facts (input to the UI encoding)").
        attr(dev_drawer_description, order, 2).
        attr(dev_drawer_description, class, "mb-4").



        elem(dev_drawer_div, div, dev_drawer_content).
        attr(dev_drawer_div, class,
            ("flex"; "min-h-0"; "flex-1"; "flex-col"; "gap-4";
             "overflow-y-auto"; "p-4"; "pt-0")).
        attr(dev_drawer_div, order, 4).

            elem(dev_state_card(S), details, dev_drawer_div) :-
                ds_state_input(S,_,_).
            attr(dev_state_card(S), class,
                ("group"; "min-w-0"; "shrink-0"; "rounded-xl"; "border";
                 "border-border"; "bg-card"; "text-card-foreground";
                 "shadow-sm")) :- ds_state_input(S,_,_).
            attr(dev_state_card(S), "aria-labelledby", dev_state_title(S)) :-
                ds_state_input(S,_,_).

                elem(dev_state_header(S), summary, dev_state_card(S)) :-
                    ds_state_input(S,_,_).
                attr(dev_state_header(S), class,
                    ("relative"; "list-none"; "cursor-pointer"; "space-y-1";
                     "rounded-xl"; "p-4"; "pr-10"; "hover:bg-muted/50";
                     "focus-visible:outline-none"; "focus-visible:ring-2";
                     "focus-visible:ring-ring"; "[&::-webkit-details-marker]:hidden")) :-
                    ds_state_input(S,_,_).
                attr(dev_state_header(S), order, 1) :- ds_state_input(S,_,_).
                attr(dev_state_header(S), style, "display: block; list-style: none;") :-
                    ds_state_input(S,_,_).

                    elem(dev_state_chevron(S), icon, dev_state_header(S)) :-
                        ds_state_input(S,_,_).
                    attr(dev_state_chevron(S), icon, "ChevronDown") :-
                        ds_state_input(S,_,_).
                    attr(dev_state_chevron(S), class,
                        ("absolute"; "right-4"; "top-4"; "size-4";
                         "text-muted-foreground"; "transition-transform";
                         "group-open:rotate-180")) :- ds_state_input(S,_,_).
                    attr(dev_state_chevron(S), order, 3) :- ds_state_input(S,_,_).

                    elem(dev_state_title(S), h3, dev_state_header(S)) :-
                        ds_state_input(S,_,_).
                    attr(dev_state_title(S), content, T) :- ds_state_input(S,T,_).
                    attr(dev_state_title(S), class, ("text-sm"; "font-semibold")) :-
                        ds_state_input(S,_,_).
                    attr(dev_state_title(S), order, 1) :- ds_state_input(S,_,_).

                    elem(dev_state_description(S), p, dev_state_header(S)) :-
                        ds_state_input(S,_,_).
                    attr(dev_state_description(S), content, D) :- ds_state_input(S,_,D).
                    attr(dev_state_description(S), class,
                        ("text-xs"; "text-muted-foreground")) :- ds_state_input(S,_,_).
                    attr(dev_state_description(S), order, 2) :- ds_state_input(S,_,_).

                elem(dev_state_elements(S), div, dev_state_card(S)) :-
                    ds_state_input(S,_,_).
                attr(dev_state_elements(S), class,
                    ("flex"; "flex-wrap"; "gap-2"; "px-4"; "pb-4")) :-
                    ds_state_input(S,_,_).
                attr(dev_state_elements(S), order, 2) :- ds_state_input(S,_,_).

                    elem(dev_state_badge(S,P), badge, dev_state_elements(S)) :-
                        ds_state_input(S,_,_), ds_state_input_elem(S,P).
                    attr(dev_state_badge(S,P), content, P) :-
                        ds_state_input(S,_,_), ds_state_input_elem(S,P).
                    attr(dev_state_badge(S,P), variant, secondary) :-
                        ds_state_input(S,_,_), ds_state_input_elem(S,P).
                    attr(dev_state_badge(S,P), class,
                        ("font-mono"; "text-xs"; "h-auto"; "max-w-full";
                         "whitespace-normal"; "break-all"; "rounded-md";
                         "px-2"; "py-1"; "text-left"; "justify-start")) :-
                        ds_state_input(S,_,_), ds_state_input_elem(S,P).

                    elem(dev_state_empty(S), p, dev_state_elements(S)) :-
                        ds_state_input(S,_,_), not ds_state_input_elem(S,_).
                    attr(dev_state_empty(S), content, "No elements.") :-
                        ds_state_input(S,_,_), not ds_state_input_elem(S,_).
                    attr(dev_state_empty(S), class,
                        ("text-xs"; "text-muted-foreground"; "italic")) :-
                        ds_state_input(S,_,_), not ds_state_input_elem(S,_).
