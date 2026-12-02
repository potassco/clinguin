% ============================================================================
% MESSAGES AS TOASTS
% Shows clinguin messages as transient toasts instead of page alerts.
% Use either this file or ui-messages.lp, not both.
%
% Enable it in ui.lp:
%     #include "ui-messages-toast.lp".
% ============================================================================

% ============================================================================
% CUSTOMIZATION
% ============================================================================

% ignore_message_id(download_success).
% ignore_message_type(info).

% ============================================================================
% CONTENT
% ============================================================================

#defined ignore_message_id/1.
#defined ignore_message_type/1.

show_toast(X) :- _clinguin_message(X,T,_,_), not ignore_message_id(X), not ignore_message_type(T).

elem(toast(X), toast, root) :- show_toast(X).
attr(toast(X), type, T) :- show_toast(X), _clinguin_message(X,T,_,_).
attr(toast(X), title, Title) :- show_toast(X), _clinguin_message(X,_,Title,_).
attr(toast(X), description, D) :- show_toast(X), _clinguin_message(X,_,_,D).
