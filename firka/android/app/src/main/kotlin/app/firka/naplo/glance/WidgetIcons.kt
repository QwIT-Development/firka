package app.firka.naplo.glance

import app.firka.naplo.R

// The subject icons the app picks by name, see icon_helper.dart. Listed one
// by one so release builds don't strip them as unused.
private val subjectIcons = mapOf(
    "applications" to R.drawable.widget_ic_subject_applications,
    "art" to R.drawable.widget_ic_subject_art,
    "attitude" to R.drawable.widget_ic_subject_attitude,
    "biology" to R.drawable.widget_ic_subject_biology,
    "career" to R.drawable.widget_ic_subject_career,
    "chemistry" to R.drawable.widget_ic_subject_chemistry,
    "code" to R.drawable.widget_ic_subject_code,
    "dance" to R.drawable.widget_ic_subject_dance,
    "database" to R.drawable.widget_ic_subject_database,
    "diligence" to R.drawable.widget_ic_subject_diligence,
    "economics" to R.drawable.widget_ic_subject_economics,
    "electricalEngineering" to R.drawable.widget_ic_subject_electrical_engineering,
    "env" to R.drawable.widget_ic_subject_env,
    "erettsegi" to R.drawable.widget_ic_subject_erettsegi,
    "film" to R.drawable.widget_ic_subject_film,
    "geography" to R.drawable.widget_ic_subject_geography,
    "grammar" to R.drawable.widget_ic_subject_grammar,
    "history" to R.drawable.widget_ic_subject_history,
    "it" to R.drawable.widget_ic_subject_it,
    "language" to R.drawable.widget_ic_subject_language,
    "linux" to R.drawable.widget_ic_subject_linux,
    "literature" to R.drawable.widget_ic_subject_literature,
    "mathematics" to R.drawable.widget_ic_subject_mathematics,
    "mechanicalEngineering" to R.drawable.widget_ic_subject_mechanical_engineering,
    "music" to R.drawable.widget_ic_subject_music,
    "networking" to R.drawable.widget_ic_subject_networking,
    "ofo" to R.drawable.widget_ic_subject_ofo,
    "pe" to R.drawable.widget_ic_subject_pe,
    "philosophy" to R.drawable.widget_ic_subject_philosophy,
    "physics" to R.drawable.widget_ic_subject_physics,
    "project" to R.drawable.widget_ic_subject_project,
    "religion" to R.drawable.widget_ic_subject_religion,
    "technika" to R.drawable.widget_ic_subject_technika,
    "theatre" to R.drawable.widget_ic_subject_theatre,
    "tourism" to R.drawable.widget_ic_subject_tourism,
)

// The school stands in for subjects the app draws with a Material icon
fun subjectIcon(name: String?): Int = subjectIcons[name] ?: R.drawable.widget_ic_school
