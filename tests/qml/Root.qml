// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

// Plasma provides these functions to every widget. Files loaded from a test find them in
// the item around it.
Item {
    function i18n(text, ...values) { return values.reduce((t, v, i) => t.replace("%" + (i + 1), v), text); }
    function i18nc(context, text, ...values) { return i18n(text, ...values); }
    function i18np(one, many, n, ...values) { return i18n(n === 1 ? one : many, n, ...values); }
}
