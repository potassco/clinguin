% ============================================================================
% # CLINGUIN UI
%
% 1. Include the templates you want to use. (all included by default)
%    Templates included with "#include "clinguin.<template>.lp".
%    will be replaced by the encodings provided by Clinguin.
% 2. Customize each enabled template with the provided options.
% 	 For further customization, you can copy the template into your project,
% 	 modify it as needed and include it in your project using a normal include.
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
	% Title shown in the menu bar
	% menubar_title("Title").

	% Subtitle shown in the menu bar (optional)
	% menubar_subtitle("What this application does as a subtitle").

	% Icon shown in the menu bar (optional) lookup options in Lucide Icons documentation: www.lucide.dev/icons
	% menubar_icon("Menu").

	% Behaviour on narrow windows (optional): icons (default), tray or wrap
	% menubar_collapse(icons).

	% Show statements for download and save (optional)
	% show_statements_for_download_and_save("").

	% Hide specific menu bar elements (optional) All included by default
	% menubar_hide(theme;browse;download;select_solution;restart;stop_browsing).

	% Browse optimization mode (optional)
	% browse_opt_mode("optN"). browse_opt_mode("opt").

	% Add your own button (optional): menubar_button(Id, Label, Icon, Operation).
	% menubar_button(clear, "Clear", "Eraser", clear_assumptions) :- _clinguin_assume(_,_).
% ---------------------------------------------------


% ### Messages
% Handles clinguin messages by showing alerts to the user
#include "clinguin.ui-messages.lp".

	% ignore_message_id(download_success;no_optimization;no_more_solutions;no_solution;unsat).
	% ignore_message_type(info;error;warning;success).
% ---------------------------------------------------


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
