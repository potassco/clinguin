%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Module Catalog
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% Modules of the overall group and ungrouped modules go to "Other modules"
catalog_module(E,S) :- primary_module_group_member(E,S), not overall_module_group(S).
catalog_module(E,other) :- module(E), overall_module_group(S) : primary_module_group_member(E,S).

catalog_section(S,Name,O) :- module_group(S,Name,O), catalog_module(_,S).
catalog_section(other,"Other modules",1000) :- catalog_module(_,other).

% "Other modules" have no requirement of their own: their target is all their credits,
% so group_status and the progress bar (requirements.lp) work as for groups
group_credits(other,C) :- catalog_section(other,_,_),
    C = #sum{ Cr,E : catalog_module(E,other), planned_module(E), map(c,E,Cr) }.
group_target(other,T) :- catalog_section(other,_,_),
    T = #sum{ Cr,E : catalog_module(E,other), map(c,E,Cr) }.

% Sections whose requirement is met start collapsed
catalog_section_open(S) :- catalog_section(S,_,_), not group_status(S,met).

elem(module_catalog, sheet, menubar_right).
attr(module_catalog, order, 3).

	elem(module_catalog_trigger, sheet(trigger), module_catalog).
	attr(module_catalog_trigger, title, "Open module catalog").
	attr(module_catalog_trigger, class,
		("inline-flex"; "h-8"; "items-center"; "gap-2"; "rounded-md"; "border"; "border-border";
		 "bg-background"; "px-3"; "text-sm"; "font-medium"; "shadow-xs"; "hover:bg-muted"; "max-sm:px-2")).

		elem(module_catalog_trigger_icon, icon, module_catalog_trigger).
		attr(module_catalog_trigger_icon, icon, "LibraryBig").

	elem(module_catalog_content, sheet(content), module_catalog).
	attr(module_catalog_content, side, "right").
	attr(module_catalog_content, class, ("w-full"; "gap-0"; "p-0"; "sm:max-w-md"; "border-border")).

		elem(module_catalog_header, sheet(header), module_catalog_content).
		attr(module_catalog_header, order, 1).
		attr(module_catalog_header, class, ("gap-1"; "border-b"; "border-border"; "px-4"; "py-3"; "pr-12"; "text-left")).

			elem(module_catalog_title, sheet(title), module_catalog_header).
			attr(module_catalog_title, order, 1).
			attr(module_catalog_title, text, "Module catalog").
			attr(module_catalog_title, class, ("text-base"; "font-semibold")).

			elem(module_catalog_description, sheet(description), module_catalog_header).
			attr(module_catalog_description, order, 2).
			attr(module_catalog_description, text, "Click a module to assign it or set a preference.").

			% Overall credits
			elem(module_catalog_total, badge, module_catalog_header) :- overall_module_group(_).
			attr(module_catalog_total, order, 3).
			attr(module_catalog_total, variant, "outline").
			attr(module_catalog_total, text, @format("{} / {} ECTS", C, L)) :- overall_module_group(S), group_credits(S,C), group_target(S,L).
			attr(module_catalog_total, class, ("mt-1"; "tabular-nums")).
			attr(module_catalog_total, class, C) :- overall_module_group(S), group_status(S,St), status_ui(St,C,_).

				elem(module_catalog_total_icon, icon, module_catalog_total) :- overall_module_group(S), group_status(S,met).
				attr(module_catalog_total_icon, icon, "CircleCheck").

		% Sections
		elem(module_catalog_list, div, module_catalog_content).
		attr(module_catalog_list, order, 2).
		attr(module_catalog_list, class, ("flex"; "min-h-0"; "flex-1"; "flex-col"; "gap-2"; "overflow-y-auto"; "p-3"; "bg-background")).

			elem(catalog_section(S), details, module_catalog_list) :- catalog_section(S,_,_).
			attr(catalog_section(S), order, O) :- catalog_section(S,_,O).
			attr(catalog_section(S), open, true) :- catalog_section_open(S).
			attr(catalog_section(S), class, ("group"; "rounded-lg"; "border"; "border-border"; "bg-card"; "shadow-xs")) :- catalog_section(S,_,_).

				elem(catalog_section_summary(S), summary, catalog_section(S)) :- catalog_section(S,_,_).
				attr(catalog_section_summary(S), order, 1) :- catalog_section(S,_,_).
				attr(catalog_section_summary(S), class,
					("flex"; "cursor-pointer"; "list-none"; "flex-col"; "gap-2"; "rounded-lg"; "p-3";
					 "hover:bg-muted/50"; "[&::-webkit-details-marker]:hidden")) :- catalog_section(S,_,_).

					elem(catalog_section_heading(S), div, catalog_section_summary(S)) :- catalog_section(S,_,_).
					attr(catalog_section_heading(S), order, 1) :- catalog_section(S,_,_).
					attr(catalog_section_heading(S), text, Name) :- catalog_section(S,Name,_).
					attr(catalog_section_heading(S), class, ("flex"; "items-center"; "gap-2";
						"text-sm"; "font-semibold")) :- catalog_section(S,_,_).

						elem(catalog_section_chevron(S), icon, catalog_section_heading(S)) :- catalog_section(S,_,_).
						attr(catalog_section_chevron(S), icon, "ChevronRight") :- catalog_section(S,_,_).
						attr(catalog_section_chevron(S), class, ("text-muted-foreground"; "transition-transform";
							"group-open:rotate-90")) :- catalog_section(S,_,_).

					credit_progress_at(catalog_section_summary(S),S,2) :- catalog_section(S,_,_), group_target(S,_).

				elem(catalog_section_list(S), div, catalog_section(S)) :- catalog_section(S,_,_).
				attr(catalog_section_list(S), order, 2) :- catalog_section(S,_,_).
				attr(catalog_section_list(S), class, ("flex"; "flex-col"; "gap-1"; "px-1.5"; "pb-1.5")) :- catalog_section(S,_,_).

					module_dialog_instance(catalog(E),E,catalog_section_list(S),list) :- catalog_module(E,S).
					module_label_badge(module_dialog_trigger(catalog(E)),E) :- catalog_module(E,_).
