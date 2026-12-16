// SPDX-License-Identifier: LGPL-2.1-or-later
// SPDX-FileCopyrightText: 2026 CharOfString <root@charofstring.cc>

#ifndef SRC_MATERIALPALETTE_H_
#define SRC_MATERIALPALETTE_H_

#include <QColor>
#include <QString>
#include <QVariantMap>

namespace LXQtPolicykit {

// Returns the canonical spelling of a scheme variant, or an empty string.
QString CanonicalColorVariant(const QString& variant);

// Generates the dialog palette roles for a seed color, variant and brightness.
QVariantMap GenerateMaterialPalette(const QColor& seed, const QString& variant,
                                    bool dark);

}  // namespace LXQtPolicykit

#endif  // SRC_MATERIALPALETTE_H_
