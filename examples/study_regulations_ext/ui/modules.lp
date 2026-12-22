%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Module Label
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% module_label/2 creates the name and ECTS. preferences.lp adds its marker;
% module_label_badge/2 additionally creates the semester badge.
elem(module_name(X), span, X) :- module_label(X,_).
attr(module_name(X), order, 1) :- module_label(X,_).
attr(module_name(X), text, Name) :- module_label(X,E), module_program(_,Name,E,_,_).
attr(module_name(X), class, ("min-w-0"; "flex-1"; "whitespace-normal"; "break-words"; "text-sm"; "font-medium")) :- module_label(X,_).

elem(module_ects(X), span, X) :- module_label(X,_).
attr(module_ects(X), order, 3) :- module_label(X,_).
attr(module_ects(X), text, @format("{} ECTS", C)) :- module_label(X,E), map(c,E,C).
attr(module_ects(X), class, ("shrink-0"; "text-xs"; "text-muted-foreground"; "tabular-nums")) :- module_label(X,_).

% placement_ui(Status, Description, BadgeVariant)
placement_ui(assigned, "Assigned to semester {}", "secondary").
placement_ui(required, "Required in semester {}", "outline").
placement_ui(suggested, "Suggested for semester {}", "outline").
placement_ui(moving, "Moving from semester {}", "outline").

elem(module_badge(X), badge, X) :- module_label_badge(X,E), module_placement(E,_,_).
attr(module_badge(X), order, 4) :- module_label_badge(X,E), module_placement(E,_,_).
attr(module_badge(X), text, @format("S{}", I)) :- module_label_badge(X,E), module_placement(E,I,_).
attr(module_badge(X), title, @format(T, I)) :- module_label_badge(X,E), module_placement(E,I,St), placement_ui(St,T,_).
attr(module_badge(X), variant, V) :- module_label_badge(X,E), module_placement(E,_,St), placement_ui(St,_,V).
attr(module_badge(X), class, ("border-dashed"; "opacity-70")) :- module_label_badge(X,E), module_placement(E,_,suggested).

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Module Dialog
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% Module locations register module_dialog_instance/4. The last argument chooses
% the compact semester-row trigger or the full-width catalog-list trigger.
dialog_module(D,E) :- module_dialog_instance(D,E,_,_).

elem(module_dialog(D), dialog, Parent) :- module_dialog_instance(D,_,Parent,_).
attr(module_dialog(D), order, 1) :- module_dialog_instance(D,_,_,row).
attr(module_dialog(D), order, R) :- module_dialog_instance(D,E,_,list), module_rank(E,R).

	elem(module_dialog_trigger(D), dialog(trigger), module_dialog(D)) :- dialog_module(D,_).
	attr(module_dialog_trigger(D), title, "Show module details") :- dialog_module(D,_).
	attr(module_dialog_trigger(D), class,
		("flex"; "min-w-0"; "items-center"; "gap-2"; "rounded-md"; "text-left"; "cursor-pointer";
		 "hover:bg-muted"; "focus-visible:outline-none"; "focus-visible:ring-2"; "focus-visible:ring-ring")) :- dialog_module(D,_).
	attr(module_dialog_trigger(D), class, ("flex-1"; "px-2"; "py-1.5")) :- module_dialog_instance(D,_,_,row).
	attr(module_dialog_trigger(D), class, ("w-full"; "px-3"; "py-2")) :- module_dialog_instance(D,_,_,list).
	module_label(module_dialog_trigger(D),E) :- dialog_module(D,E).

	elem(module_dialog_content(D), dialog(content), module_dialog(D)) :- dialog_module(D,_).
	attr(module_dialog_content(D), class, "sm:max-w-lg") :- dialog_module(D,_).

		elem(module_dialog_header(D), dialog(header), module_dialog_content(D)) :- dialog_module(D,_).
		attr(module_dialog_header(D), order, 1) :- dialog_module(D,_).

			elem(module_dialog_title(D), dialog(title), module_dialog_header(D)) :- dialog_module(D,_).
			attr(module_dialog_title(D), order, 1) :- dialog_module(D,_).
			attr(module_dialog_title(D), text, Name) :- dialog_module(D,E), module_program(_,Name,E,_,_).

			elem(module_dialog_description(D), dialog(description), module_dialog_header(D)) :- dialog_module(D,_).
			attr(module_dialog_description(D), order, 2) :- dialog_module(D,_).
			attr(module_dialog_description(D), text, @format("{} · {} ECTS", E, C)) :- dialog_module(D,E), map(c,E,C).

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Module Information
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% module_information_field(Module, Key, Label, Value, Order)
module_information_field(E,status,"Status",@format(T,I),1) :- module_placement(E,I,St), placement_ui(St,T,_).
module_information_field(E,status,"Status","Not planned",1) :- module(E), not planned_module(E).

module_information_field(E,group,"Group",Name,2) :- primary_module_group_member(E,S), module_group(S,Name,_), not overall_module_group(S).

module_information_field(E,module_id,"Module ID",ID,3) :- module_program(ID,_,E,_,_), ID != "".

% One row per distinct exam type and title (msc is listed twice in the instance)
exam_type("PL",  "Graded exam",         1).
exam_type("PNL", "Secondary exam",      2).
exam_type("SL",  "Ungraded coursework", 3).

module_exam(E,X,T,Title) :-
    examination(X,_,Title,T,E,_),
    #count{ Y : examination(Y,_,Title,T,E,_), Y < X } = 0.

module_information_field(E,exam(X),Label,Title,10+O) :- module_exam(E,X,T,Title), exam_type(T,Label,O).

dialog_field(D,K) :- dialog_module(D,E), module_information_field(E,K,_,_,_).

elem(module_dialog_information(D), div, module_dialog_content(D)) :- dialog_module(D,_).
attr(module_dialog_information(D), order, 2) :- dialog_module(D,_).
attr(module_dialog_information(D), class,
	("flex"; "flex-col"; "gap-3"; "rounded-lg"; "border"; "border-border"; "bg-muted/30"; "p-4"; "text-sm")) :- dialog_module(D,_).

	elem(module_dialog_information_row(D,K), div, module_dialog_information(D)) :- dialog_field(D,K).
	attr(module_dialog_information_row(D,K), order, O) :- dialog_module(D,E), module_information_field(E,K,_,_,O).
	attr(module_dialog_information_row(D,K), class, ("flex"; "items-start"; "justify-between"; "gap-4")) :- dialog_field(D,K).

		elem(module_dialog_information_label(D,K), span, module_dialog_information_row(D,K)) :- dialog_field(D,K).
		attr(module_dialog_information_label(D,K), order, 1) :- dialog_field(D,K).
		attr(module_dialog_information_label(D,K), text, L) :- dialog_module(D,E), module_information_field(E,K,L,_,_).
		attr(module_dialog_information_label(D,K), class, ("shrink-0"; "text-muted-foreground")) :- dialog_field(D,K).

		elem(module_dialog_information_value(D,K), span, module_dialog_information_row(D,K)) :- dialog_field(D,K).
		attr(module_dialog_information_value(D,K), order, 2) :- dialog_field(D,K).
		attr(module_dialog_information_value(D,K), text, V) :- dialog_module(D,E), module_information_field(E,K,_,V,_).
		attr(module_dialog_information_value(D,K), class, ("min-w-0"; "text-right"; "font-medium"; "break-words")) :- dialog_field(D,K).

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Dialog Sections
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% dialog_section/5 creates a title and hint on the left and a control on the
% right. preferences.lp registers the preference section through this predicate.
elem(dialog_section(D,K), section, module_dialog_content(D)) :- dialog_section(D,K,_,_,_).
attr(dialog_section(D,K), order, O) :- dialog_section(D,K,_,_,O).
attr(dialog_section(D,K), class, ("flex"; "items-center"; "justify-between"; "gap-4"; "border-t";
	"border-border/60"; "pt-4")) :- dialog_section(D,K,_,_,_).

	elem(dialog_section_text(D,K), div, dialog_section(D,K)) :- dialog_section(D,K,_,_,_).
	attr(dialog_section_text(D,K), order, 1) :- dialog_section(D,K,_,_,_).
	attr(dialog_section_text(D,K), class, ("min-w-0"; "flex-1")) :- dialog_section(D,K,_,_,_).

		elem(dialog_section_title(D,K), h3, dialog_section_text(D,K)) :- dialog_section(D,K,_,_,_).
		attr(dialog_section_title(D,K), order, 1) :- dialog_section(D,K,_,_,_).
		attr(dialog_section_title(D,K), text, T) :- dialog_section(D,K,T,_,_).
		attr(dialog_section_title(D,K), class, ("text-sm"; "font-semibold")) :- dialog_section(D,K,_,_,_).

		elem(dialog_section_hint(D,K), p, dialog_section_text(D,K)) :- dialog_section(D,K,_,_,_).
		attr(dialog_section_hint(D,K), order, 2) :- dialog_section(D,K,_,_,_).
		attr(dialog_section_hint(D,K), text, H) :- dialog_section(D,K,_,H,_).
		attr(dialog_section_hint(D,K), class, ("text-xs"; "text-muted-foreground")) :- dialog_section(D,K,_,_,_).

% A trigger text registered by a feature creates its shared dropdown structure.
dialog_menu(D,K) :- dialog_menu_trigger_text(D,K,_).

elem(dialog_menu(D,K), dropdown_menu, dialog_section(D,K)) :- dialog_menu(D,K).
attr(dialog_menu(D,K), order, 2) :- dialog_menu(D,K).

	elem(dialog_menu_trigger(D,K), dropdown_menu(trigger), dialog_menu(D,K)) :- dialog_menu(D,K).
	attr(dialog_menu_trigger(D,K), text, T) :- dialog_menu_trigger_text(D,K,T).
	attr(dialog_menu_trigger(D,K), class,
		("inline-flex"; "min-w-40"; "items-center"; "justify-start"; "gap-2"; "rounded-md"; "border"; "border-border";
		 "bg-background"; "px-3"; "py-2"; "text-sm"; "shadow-xs"; "hover:bg-muted")) :- dialog_menu(D,K).

	elem(dialog_menu_content(D,K), dropdown_menu(content), dialog_menu(D,K)) :- dialog_menu(D,K).
	attr(dialog_menu_content(D,K), align, "end") :- dialog_menu(D,K).
	attr(dialog_menu_content(D,K), class, "w-56") :- dialog_menu(D,K).

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Semester Assignment
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

dialog_section(D,semester,"Semester","Assign this module to a feasible semester.",3) :- dialog_module(D,_).

% A menu if the module can be (un)assigned, otherwise a disabled button with the reason
dialog_menu_trigger_text(D,semester,@format("Semester {}",I)) :- dialog_module(D,E), module_placement(E,I,assigned).
dialog_menu_trigger_text(D,semester,"Assign to semester") :- dialog_module(D,E), module_addable_to_semester(E,_).

assignment_static(E,@format("Required in semester {}",I)) :- module_placement(E,I,required).
assignment_static(E,"Being moved") :- moving_module(E,_).
assignment_unavailable(E) :-
    module(E), not assigned_module(E), not module_addable_to_semester(E,_), not module_placement(E,_,required).
assignment_static(E,"Excluded by preference") :- assignment_unavailable(E), active_module_preference(E,exclude(hard)).
assignment_static(E,"Cannot be assigned") :- assignment_unavailable(E), not active_module_preference(E,exclude(hard)).

	elem(module_assignment_icon(D), icon, dialog_menu_trigger(D,semester)) :- dialog_menu(D,semester).
	attr(module_assignment_icon(D), icon, "CalendarCheck") :- dialog_menu(D,semester), dialog_module(D,E), assigned_module(E).
	attr(module_assignment_icon(D), icon, "CalendarPlus") :- dialog_menu(D,semester), dialog_module(D,E), not assigned_module(E).

	elem(module_assignment_option(D,I), dropdown_menu(item), dialog_menu_content(D,semester)) :- dialog_module(D,E), module_addable_to_semester(E,I).
	attr(module_assignment_option(D,I), order, I) :- dialog_module(D,E), module_addable_to_semester(E,I).
	attr(module_assignment_option(D,I), text, @format("Semester {}",I)) :- dialog_module(D,E), module_addable_to_semester(E,I).
	when(module_assignment_option(D,I), click, call, add_assumption(in(E,s(I)),true)) :- dialog_module(D,E), module_addable_to_semester(E,I).

	elem(module_unassign_option(D), dropdown_menu(item), dialog_menu_content(D,semester)) :- dialog_module(D,E), module_placement(E,_,assigned).
	attr(module_unassign_option(D), order, 100) :- dialog_module(D,E), module_placement(E,_,assigned).
	attr(module_unassign_option(D), text, "Unassign module") :- dialog_module(D,E), module_placement(E,_,assigned).
	attr(module_unassign_option(D), variant, "destructive") :- dialog_module(D,E), module_placement(E,_,assigned).
	when(module_unassign_option(D), click, call, remove_assumption(in(E,s(I)))) :- dialog_module(D,E), module_placement(E,I,assigned).

	elem(module_assignment_static(D), button, dialog_section(D,semester)) :- dialog_module(D,E), assignment_static(E,_).
	attr(module_assignment_static(D), order, 2) :- dialog_module(D,E), assignment_static(E,_).
	attr(module_assignment_static(D), text, T) :- dialog_module(D,E), assignment_static(E,T).
	attr(module_assignment_static(D), disabled, true) :- dialog_module(D,E), assignment_static(E,_).
	attr(module_assignment_static(D), variant, "outline") :- dialog_module(D,E), assignment_static(E,_).
	attr(module_assignment_static(D), class, ("min-w-40"; "justify-start"; "text-muted-foreground")) :- dialog_module(D,E), assignment_static(E,_).
