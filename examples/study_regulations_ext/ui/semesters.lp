%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Semester Cards
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% Winter semesters admit no summer modules and vice versa (instance)
semester_season(I, "Snowflake", "text-sky-500") :- semester(I), empty(int(m(s),s(I))).
semester_season(I, "Sun", "text-amber-500") :- semester(I), empty(int(m(w),s(I))).

semester_credits(I,Total) :- semester(I),
    Total = #sum{ C,E : displayed_module(E,I), map(c,E,C) }.

elem(semester_container(I), card, semester_display_container) :- semester(I).
attr(semester_container(I), order, I) :- semester(I).
attr(semester_container(I), size, "sm") :- semester(I).

	elem(semester_header_container(I), card(header), semester_container(I)) :- semester(I).
	attr(semester_header_container(I), order, 1) :- semester(I).
	attr(semester_header_container(I), class, ("items-center"; "border-b"; "border-border"; "pb-3")) :- semester(I).

		elem(semester_label(I), card(title), semester_header_container(I)) :- semester(I).
		attr(semester_label(I), order, 1) :- semester(I).
		attr(semester_label(I), text, @format("Semester {}", I)) :- semester(I).
		attr(semester_label(I), class, ("row-span-2"; "flex"; "items-center"; "gap-1.5";
			"text-base"; "font-semibold"; "tracking-tight")) :- semester(I).

			elem(semester_season_icon(I), icon, semester_label(I)) :- semester_season(I,_,_).
			attr(semester_season_icon(I), icon, Icon) :- semester_season(I,Icon,_).
			attr(semester_season_icon(I), icon_size, "size-3.5") :- semester_season(I,_,_).
			attr(semester_season_icon(I), class, C) :- semester_season(I,_,C).

		elem(semester_header_action(I), card(action), semester_header_container(I)) :- semester(I).
		attr(semester_header_action(I), order, 3) :- semester(I).
		attr(semester_header_action(I), class, "self-center") :- semester(I).

	elem(semester_modules_container(I), card(content), semester_container(I)) :- semester(I).
	attr(semester_modules_container(I), order, 2) :- semester(I).
	attr(semester_modules_container(I), class, ("flex"; "min-h-32"; "flex-1"; "flex-col"; "gap-2")) :- semester(I).

		elem(empty_semester(I), p, semester_modules_container(I)) :- semester(I), not displayed_module(_,I).
		attr(empty_semester(I), text, "No modules assigned") :- semester(I), not displayed_module(_,I).
		attr(empty_semester(I), class, ("py-8"; "text-center"; "text-sm"; "text-muted-foreground"))
			:- semester(I), not displayed_module(_,I).

	elem(semester_statistics(I), card(footer), semester_container(I)) :- semester(I).
	attr(semester_statistics(I), order, 3) :- semester(I).
	attr(semester_statistics(I), class, ("justify-between"; "border-t"; "border-border/60";
		"text-xs"; "text-muted-foreground")) :- semester(I).

		elem(semester_statistics_label(I), span, semester_statistics(I)) :- semester(I).
		attr(semester_statistics_label(I), order, 1) :- semester(I).
		attr(semester_statistics_label(I), text, "Credits") :- semester(I).

		elem(semester_statistics_value(I), span, semester_statistics(I)) :- semester(I).
		attr(semester_statistics_value(I), order, 2) :- semester(I).
		attr(semester_statistics_value(I), text, @format("{} ECTS", Total)) :- semester_credits(I,Total).
		attr(semester_statistics_value(I), class, ("font-medium"; "text-foreground"; "tabular-nums")) :- semester(I).

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Module Rows
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

elem(displayed_module_row(I,E), div, semester_modules_container(I)) :- displayed_module(E,I).
attr(displayed_module_row(I,E), order, R) :- displayed_module(E,I), module_rank(E,R).
attr(displayed_module_row(I,E), class, ("flex"; "items-center"; "gap-1"; "rounded-md"; "border";
	"border-border"; "p-1")) :- displayed_module(E,I).
attr(displayed_module_row(I,E), class, "bg-background") :- module_placement(E,I,assigned).
attr(displayed_module_row(I,E), class, ("cursor-grab"; "border-primary"; "bg-background"; "shadow-sm")) :- module_placement(E,I,moving).
attr(displayed_module_row(I,E), class, ("border-dashed"; "bg-muted/40"; "text-muted-foreground"))
	:- module_placement(E,I,(required;suggested)).

% module.lp turns this registration into the row's details trigger.
module_dialog_instance(semester(I,E),E,displayed_module_row(I,E),row) :- displayed_module(E,I).

% module_row_action(I,E,Key,Icon,Label,Action); move and cancel come from move.lp
module_row_action(I,E,remove,"Trash2","Remove from semester",remove_assumption(in(E,s(I)))) :- module_placement(E,I,assigned).
module_row_action(I,E,keep,"Pin","Keep in this semester",add_assumption(in(E,s(I)),true)) :- module_placement(E,I,suggested).

	elem(module_row_button(I,E,K), button, displayed_module_row(I,E)) :- module_row_action(I,E,K,_,_,_).
	attr(module_row_button(I,E,K), order, 2) :- module_row_action(I,E,K,_,_,_), K != remove.
	attr(module_row_button(I,E,remove), order, 3) :- module_row_action(I,E,remove,_,_,_).
	attr(module_row_button(I,E,K), variant, "ghost") :- module_row_action(I,E,K,_,_,_).
	attr(module_row_button(I,E,K), size, "icon") :- module_row_action(I,E,K,_,_,_).
	attr(module_row_button(I,E,K), title, Label) :- module_row_action(I,E,K,_,Label,_).
	attr(module_row_button(I,E,K), "aria-label", Label) :- module_row_action(I,E,K,_,Label,_).
	attr(module_row_button(I,E,K), class, ("size-7"; "shrink-0"; "text-muted-foreground")) :- module_row_action(I,E,K,_,_,_).
	attr(module_row_button(I,E,remove), class, ("hover:bg-destructive/10"; "hover:text-destructive")) :- module_row_action(I,E,remove,_,_,_).
	when(module_row_button(I,E,K), click, call, Action) :- module_row_action(I,E,K,_,_,Action).

		elem(module_row_button_icon(I,E,K), icon, module_row_button(I,E,K)) :- module_row_action(I,E,K,_,_,_).
		attr(module_row_button_icon(I,E,K), icon, Icon) :- module_row_action(I,E,K,Icon,_,_).

		% Icon swapped in on hover: module_row_hover_icon(Key,Icon)
		#defined module_row_hover_icon/2.
		row_hover_action(I,E,K,Icon) :- module_row_action(I,E,K,_,_,_), module_row_hover_icon(K,Icon).
		attr(module_row_button(I,E,K), class, "group/row-action") :- row_hover_action(I,E,K,_).
		attr(module_row_button_icon(I,E,K), class, "group-hover/row-action:hidden") :- row_hover_action(I,E,K,_).
		elem(module_row_button_hover_icon(I,E,K), icon, module_row_button(I,E,K)) :- row_hover_action(I,E,K,_).
		attr(module_row_button_hover_icon(I,E,K), icon, Icon) :- row_hover_action(I,E,K,Icon).
		attr(module_row_button_hover_icon(I,E,K), class, ("hidden"; "group-hover/row-action:block")) :- row_hover_action(I,E,K,_).

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Semester Assignment Menu
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

assign_menu_group(I,S) :- module_addable_to_semester(E,I), primary_module_group_member(E,S).
assign_menu_group_has_previous(I,S) :-
    assign_menu_group(I,S), module_group(S,_,O),
    assign_menu_group(I,T), module_group(T,_,P), P < O.

elem(assign_module_dropdown(I), dropdown_menu, semester_header_action(I)) :- semester(I).

	elem(assign_module_trigger(I), dropdown_menu(trigger), assign_module_dropdown(I)) :- semester(I).
	attr(assign_module_trigger(I), title, "Assign module") :- semester(I).
	attr(assign_module_trigger(I), "aria-label", "Assign module") :- semester(I).
	attr(assign_module_trigger(I), class, ("inline-flex"; "size-8"; "items-center"; "justify-center";
		"rounded-md"; "border"; "border-border"; "bg-background"; "shadow-xs"; "hover:bg-muted")) :- semester(I).

		elem(assign_module_icon(I), icon, assign_module_trigger(I)) :- semester(I).
		attr(assign_module_icon(I), icon, "Plus") :- semester(I).

	elem(assign_module_content(I), dropdown_menu(content), assign_module_dropdown(I)) :- semester(I).
	attr(assign_module_content(I), align, "end") :- semester(I).
	attr(assign_module_content(I), side_offset, 6) :- semester(I).
	attr(assign_module_content(I), class, ("w-72"; "max-h-80"; "overflow-y-auto")) :- semester(I).

		elem(assign_module_none(I), dropdown_menu(label), assign_module_content(I)) :- semester(I), not module_addable_to_semester(_,I).
		attr(assign_module_none(I), text, "No module can be added to this semester") :- semester(I), not module_addable_to_semester(_,I).

		elem(assign_module_group(I,S), dropdown_menu(group), assign_module_content(I)) :- assign_menu_group(I,S).
		attr(assign_module_group(I,S), order, O) :- assign_menu_group(I,S), module_group(S,_,O).

			elem(assign_module_group_separator(I,S), dropdown_menu(separator), assign_module_group(I,S)) :- assign_menu_group_has_previous(I,S).
			attr(assign_module_group_separator(I,S), order, 0) :- assign_menu_group_has_previous(I,S).

			elem(assign_module_group_heading(I,S), dropdown_menu(group_heading), assign_module_group(I,S)) :- assign_menu_group(I,S).
			attr(assign_module_group_heading(I,S), order, 1) :- assign_menu_group(I,S).
			attr(assign_module_group_heading(I,S), text, Name) :- assign_menu_group(I,S), module_group(S,Name,_).

			elem(assign_module_option(I,E), dropdown_menu(item), assign_module_group(I,S))
				:- module_addable_to_semester(E,I), primary_module_group_member(E,S).
			attr(assign_module_option(I,E), order, R+2) :- module_addable_to_semester(E,I), module_rank(E,R).
			attr(assign_module_option(I,E), title, E) :- module_addable_to_semester(E,I).
			module_label(assign_module_option(I,E),E) :- module_addable_to_semester(E,I).
			when(assign_module_option(I,E), click, call, add_assumption(in(E,s(I)),true)) :- module_addable_to_semester(E,I).
