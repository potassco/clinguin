%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Page Layout
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

elem(main_container, div, ui_content).
attr(main_container, class, ("mx-auto"; "flex"; "w-full"; "max-w-7xl"; "flex-col"; "gap-4"; "p-4"; "md:p-6")).

	elem(plan_summary, section, main_container).
	attr(plan_summary, order, 1).
	attr(plan_summary, class, ("flex"; "flex-col"; "gap-3"; "rounded-xl"; "border";
		"border-border"; "bg-card"; "p-4"; "shadow-sm")).

		elem(plan_summary_title, h2, plan_summary).
		attr(plan_summary_title, order, 1).
		attr(plan_summary_title, text, "Study plan progress").
		attr(plan_summary_title, class, ("text-sm"; "font-semibold")).

		credit_progress_at(plan_summary,S,2) :- overall_module_group(S).

	% Only shown while browsing; its children are dropped together with it
	elem(browsing_notice, div, main_container) :- _clinguin_browsing.
	attr(browsing_notice, order, 2).
	attr(browsing_notice, role, "status").
	attr(browsing_notice, class, ("flex"; "items-start"; "gap-3"; "rounded-lg"; "border"; "border-primary/20";
		"bg-primary/5"; "px-4"; "py-3")).

		elem(browsing_notice_icon, icon, browsing_notice).
		attr(browsing_notice_icon, order, 1).
		attr(browsing_notice_icon, icon, "Info").
		attr(browsing_notice_icon, class, ("mt-0.5"; "shrink-0"; "text-primary")).

		elem(browsing_notice_text, div, browsing_notice).
		attr(browsing_notice_text, order, 2).
		attr(browsing_notice_text, class, ("flex"; "flex-col"; "gap-0.5")).

			elem(browsing_notice_title, p, browsing_notice_text).
			attr(browsing_notice_title, order, 1).
			attr(browsing_notice_title, text, "Viewing a suggested plan").
			attr(browsing_notice_title, class, ("text-sm"; "font-medium")).

			elem(browsing_notice_description, p, browsing_notice_text).
			attr(browsing_notice_description, order, 2).
			attr(browsing_notice_description, text,
				"Dashed modules are suggestions. Pin a module to keep it, or click 'Select solution' to keep the whole plan.").
			attr(browsing_notice_description, class, ("text-xs"; "text-muted-foreground")).

	elem(semester_display_container, div, main_container).
	attr(semester_display_container, order, 3).
	attr(semester_display_container, class, ("grid"; "w-full"; "gap-4")).
	attr(semester_display_container, style, "grid-template-columns:repeat(auto-fit,minmax(16rem,1fr))").
