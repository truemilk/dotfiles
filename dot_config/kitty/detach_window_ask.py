# Same as `detach_window ask`, but with "New tab" listed first.
# Mapped in keybindings.conf: map cmd+g kitten detach_window_ask.py

from kittens.tui.handler import result_handler


def main(args: list[str]) -> None:
    pass


@result_handler(no_ui=True)
def handle_result(args: list[str], answer: str, target_window_id: int, boss) -> None:
    w = boss.window_id_map.get(target_window_id)
    if w is None:
        return
    current_tab = w.tabref()

    items = [('new_tab', 'New tab')]
    items += [(t.id, t.effective_title) for t in boss.all_tabs if t is not current_tab]
    items.append(('new_os_window', 'New OS Window'))

    def chosen(ans) -> None:
        if ans is None:
            return
        if ans == 'new_os_window':
            boss._move_window_to(w, target_os_window_id='new')
        else:
            boss._move_window_to(w, target_tab_id=ans)

    boss.choose_entry('Choose a tab to move the window to', items, chosen)
