// SPDX-License-Identifier: LGPL-2.1-or-later
// SPDX-FileCopyrightText: 2026 CharOfString <root@charofstring.cc>

#include "src/materialpalette.h"

#include <memory>

#include "lib/material-color-utilities/cpp/cam/hct.h"
#include "lib/material-color-utilities/cpp/dynamiccolor/dynamic_scheme.h"
#include "lib/material-color-utilities/cpp/scheme/scheme_content.h"
#include "lib/material-color-utilities/cpp/scheme/scheme_expressive.h"
#include "lib/material-color-utilities/cpp/scheme/scheme_fidelity.h"
#include "lib/material-color-utilities/cpp/scheme/scheme_fruit_salad.h"
#include "lib/material-color-utilities/cpp/scheme/scheme_monochrome.h"
#include "lib/material-color-utilities/cpp/scheme/scheme_neutral.h"
#include "lib/material-color-utilities/cpp/scheme/scheme_rainbow.h"
#include "lib/material-color-utilities/cpp/scheme/scheme_tonal_spot.h"
#include "lib/material-color-utilities/cpp/scheme/scheme_vibrant.h"

namespace LXQtPolicykit {

namespace {

using material_color_utilities::DynamicScheme;
using material_color_utilities::Hct;

QString VariantKey(const QString& variant) {
  QString key = variant.trimmed().toLower();
  if (key.startsWith(QLatin1String("scheme-"))) key.remove(0, 7);
  return key.remove(QLatin1Char('-'))
      .remove(QLatin1Char('_'))
      .remove(QLatin1Char(' '));
}

std::unique_ptr<DynamicScheme> MakeScheme(const Hct& hct,
                                          const QString& variant, bool dark) {
  const QString key = VariantKey(variant);
  if (key == QLatin1String("content"))
    return std::make_unique<material_color_utilities::SchemeContent>(hct, dark,
                                                                     0.0);
  if (key == QLatin1String("expressive"))
    return std::make_unique<material_color_utilities::SchemeExpressive>(
        hct, dark, 0.0);
  if (key == QLatin1String("fidelity"))
    return std::make_unique<material_color_utilities::SchemeFidelity>(hct, dark,
                                                                      0.0);
  if (key == QLatin1String("fruitsalad"))
    return std::make_unique<material_color_utilities::SchemeFruitSalad>(
        hct, dark, 0.0);
  if (key == QLatin1String("monochrome"))
    return std::make_unique<material_color_utilities::SchemeMonochrome>(
        hct, dark, 0.0);
  if (key == QLatin1String("neutral"))
    return std::make_unique<material_color_utilities::SchemeNeutral>(hct, dark,
                                                                     0.0);
  if (key == QLatin1String("rainbow"))
    return std::make_unique<material_color_utilities::SchemeRainbow>(hct, dark,
                                                                     0.0);
  if (key == QLatin1String("vibrant"))
    return std::make_unique<material_color_utilities::SchemeVibrant>(hct, dark,
                                                                     0.0);
  return std::make_unique<material_color_utilities::SchemeTonalSpot>(hct, dark,
                                                                     0.0);
}

QColor ToColor(material_color_utilities::Argb argb) {
  return QColor::fromRgb(static_cast<QRgb>(argb));
}

}  // namespace

QString CanonicalColorVariant(const QString& variant) {
  const QString key = VariantKey(variant);
  if (key == QLatin1String("tonalspot")) return QStringLiteral("tonal-spot");
  if (key == QLatin1String("content")) return QStringLiteral("content");
  if (key == QLatin1String("expressive")) return QStringLiteral("expressive");
  if (key == QLatin1String("fidelity")) return QStringLiteral("fidelity");
  if (key == QLatin1String("fruitsalad")) return QStringLiteral("fruit-salad");
  if (key == QLatin1String("monochrome")) return QStringLiteral("monochrome");
  if (key == QLatin1String("neutral")) return QStringLiteral("neutral");
  if (key == QLatin1String("vibrant")) return QStringLiteral("vibrant");
  if (key == QLatin1String("rainbow")) return QStringLiteral("rainbow");
  return {};
}

QVariantMap GenerateMaterialPalette(const QColor& seed, const QString& variant,
                                    bool dark) {
  if (!seed.isValid()) return {};

  const material_color_utilities::Argb argb =
      static_cast<material_color_utilities::Argb>(
          qRgb(seed.red(), seed.green(), seed.blue()));
  const auto scheme = MakeScheme(Hct(argb), variant, dark);
  return {
      {QStringLiteral("primary"), ToColor(scheme->GetPrimary())},
      {QStringLiteral("surface_bg"), ToColor(scheme->GetSurface())},
      {QStringLiteral("surface_container"),
       ToColor(scheme->GetSurfaceContainer())},
      {QStringLiteral("surface_container_high"),
       ToColor(scheme->GetSurfaceContainerHigh())},
      {QStringLiteral("surface_fg"), ToColor(scheme->GetOnSurface())},
      {QStringLiteral("surface_variant_fg"),
       ToColor(scheme->GetOnSurfaceVariant())},
      {QStringLiteral("secondary_container"),
       ToColor(scheme->GetSecondaryContainer())},
      {QStringLiteral("secondary_container_fg"),
       ToColor(scheme->GetOnSecondaryContainer())},
  };
}

}  // namespace LXQtPolicykit
