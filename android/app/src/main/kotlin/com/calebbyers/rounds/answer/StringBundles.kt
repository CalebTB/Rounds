package com.calebbyers.rounds.answer

import android.os.Bundle

/** A push's data as an intent carries it. */
internal fun Map<String, String>.toBundle(): Bundle =
    Bundle().also { bundle -> forEach { (key, value) -> bundle.putString(key, value) } }

/** The strings in a bundle; anything else in it is left out. */
internal fun Bundle.toStringMap(): Map<String, String> =
    keySet().mapNotNull { key -> getString(key)?.let { key to it } }.toMap()
