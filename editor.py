"""KWrite, Kate and KDevelop: a color theme that matches Veil.

KDE picks it by itself: when no theme is chosen by hand, the editor looks for one whose background
is the same as the background of the color scheme.
"""
import json, os
from colors import BG, FG, ratio

BACKGROUND = BG['View'][0]
PLAIN, QUIET, COMMENT = 'dde5ef', 'a9b6c6', '7c8ea6'
ICE, SKY, TEAL, MINT, LAVENDER, AMBER, SAND, ROSE = '9cc6f0', '7fb0e0', '74c3cf', '95d8b3', 'b9abe6', 'e3ab6e', 'e3c98f', 'e57f86'

STYLES = {
    'Normal': PLAIN, 'Variable': 'c9d6e6', 'Operator': QUIET, 'Others': MINT,
    'Keyword': (ICE, 'bold'), 'ControlFlow': (SKY, 'bold'), 'Extension': (ICE, 'bold'), 'Attribute': ICE, 'RegionMarker': (ICE, '1d3046'),
    'Function': TEAL, 'BuiltIn': TEAL, 'SpecialChar': TEAL,
    'String': MINT, 'VerbatimString': MINT, 'SpecialString': MINT, 'Char': MINT,
    'DataType': LAVENDER, 'Preprocessor': LAVENDER, 'Import': LAVENDER, 'Annotation': LAVENDER,
    'DecVal': AMBER, 'BaseN': AMBER, 'Float': AMBER, 'Constant': (AMBER, 'bold'),
    'Comment': (COMMENT, 'italic'), 'Documentation': '8fa3bc', 'CommentVar': '9fb2c8', 'Information': SAND,
    'Warning': AMBER, 'Error': (ROSE, 'underline'), 'Alert': (ROSE, 'bold', '3a242c'),
}
EDITOR = {
    'BackgroundColor': BACKGROUND, 'CurrentLine': '1b222e', 'IconBorder': '19202a', 'Separator': '2a3341', 'LineNumbers': '71839b', 'CurrentLineNumber': 'c3cedb',
    'TextSelection': '33506f', 'SearchHighlight': '3d4f2f', 'ReplaceHighlight': '5a4a2a', 'BracketMatching': '3b5575', 'CodeFolding': '22384f', 'IndentationLine': '2a3341',
    'TabMarker': '3a465a', 'WordWrapMarker': '2a3341', 'SpellChecking': ROSE, 'ModifiedLines': AMBER, 'SavedLines': '78c49b',
    'MarkBookmark': SKY, 'MarkBreakpointActive': ROSE, 'MarkBreakpointReached': SAND, 'MarkBreakpointDisabled': LAVENDER, 'MarkExecution': '566274', 'MarkWarning': AMBER, 'MarkError': ROSE,
    'TemplateBackground': '1d2532', 'TemplatePlaceholder': '1f3a4a', 'TemplateFocusedPlaceholder': '29506a', 'TemplateReadOnlyPlaceholder': '3a242c',
}


def style(value):
    colour, *extras = value if isinstance(value, tuple) else (value,)
    out = {'text-color': '#' + colour, 'selected-text-color': '#ffffff' if colour in (PLAIN, QUIET, COMMENT) else '#' + colour}
    for extra in extras:
        out.update({extra: True} if extra in ('bold', 'italic', 'underline') else {'background-color': '#' + extra})
    return out


def build(folder):
    os.makedirs(folder, exist_ok=True)
    theme = {
        'metadata': {'copyright': ['SPDX-FileCopyrightText: 2026 wirekurosastak'], 'license': 'SPDX-License-Identifier: MIT', 'revision': 1, 'name': 'Veil'},
        'editor-colors': {k: '#' + v for k, v in EDITOR.items()},
        'text-styles': {k: style(v) for k, v in STYLES.items()},
    }
    with open(folder + 'veil.theme', 'w') as f:
        json.dump(theme, f, indent=4)
    # For the app style: the same, but see-through. Together with the glass of the window it is as dark as Content in style/veilstyle.cpp.
    theme['metadata']['name'] = 'Veil Glass'
    for part, strength in (('BackgroundColor', 'a5'), ('IconBorder', 'db')):
        theme['editor-colors'][part] = f'#{strength}{EDITOR[part]}'
    with open(folder + 'veil-glass.theme', 'w') as f:
        json.dump(theme, f, indent=4)


def low_contrast():
    """Text colours that would be hard to read (used by check.py)."""
    return [k for k, v in STYLES.items() if ratio(v[0] if isinstance(v, tuple) else v, BACKGROUND) < 4.5]


if __name__ == '__main__':
    for name, value in STYLES.items():
        print(f'{name:16}{ratio(value[0] if isinstance(value, tuple) else value, BACKGROUND):5.1f}')
