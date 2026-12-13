import 'dart:math';
import 'package:flutter/material.dart';
import 'difficulty.dart';

/// A card face: a Material icon with its fixed signature color.
/// Every pair on the board shares one face, so color + shape both help recall.
class CardFace {
  final IconData icon;
  final Color color;
  const CardFace(this.icon, this.color);
}

/// Face pool. Icons are deliberately common and unambiguous at small sizes;
/// each keeps the same color in every game so pairs are easy to recognize.
const cardFaces = <CardFace>[
  CardFace(Icons.pets_rounded, Color(0xFFB07542)), // paw / warm brown
  CardFace(Icons.star_rounded, Color(0xFFF2B33D)), // star / gold
  CardFace(Icons.favorite_rounded, Color(0xFFE85D75)), // heart / rose
  CardFace(Icons.anchor_rounded, Color(0xFF3E7CB9)), // anchor / navy
  CardFace(Icons.eco_rounded, Color(0xFF5FA85C)), // leaf / green
  CardFace(Icons.bolt_rounded, Color(0xFFF08A24)), // bolt / orange
  CardFace(Icons.cloud_rounded, Color(0xFF64A8D8)), // cloud / sky
  CardFace(Icons.key_rounded, Color(0xFF6B7FD7)), // key / indigo
  CardFace(Icons.music_note_rounded, Color(0xFF9B59D0)), // note / violet
  CardFace(Icons.beach_access_rounded, Color(0xFFF07857)), // parasol / coral
  CardFace(Icons.cake_rounded, Color(0xFFE87FB0)), // cake / pink
  CardFace(Icons.casino_rounded, Color(0xFFCF4444)), // dice / red
  CardFace(Icons.directions_bike_rounded, Color(0xFF3FA8A0)), // bike / teal
  CardFace(Icons.local_florist_rounded, Color(0xFFDB66C4)), // flower / orchid
  CardFace(Icons.wb_sunny_rounded, Color(0xFFF5C531)), // sun / yellow
  CardFace(Icons.ac_unit_rounded, Color(0xFF56BEE0)), // snowflake / ice
  CardFace(Icons.lightbulb_rounded, Color(0xFF9FBF3B)), // bulb / lime
  CardFace(Icons.umbrella_rounded, Color(0xFF5A6FC0)), // umbrella / blue
];

/// One card on the board. Pure state, no UI.
class MemoryCard {
  MemoryCard(this.face);

  final CardFace face;
  bool faceUp = false;
  bool matched = false;
}

/// Builds a shuffled deck for [spec]: picks the needed number of faces
/// from the pool, duplicates each once, and shuffles the result.
///
/// Pure given a [seed]: the same seed always yields the same card order,
/// which powers the Daily Deck and the gameplay tests.
List<MemoryCard> buildDeck(LevelSpec spec, {int? seed}) {
  assert(cardFaces.length >= spec.pairs);
  final r = seed == null ? Random() : Random(seed);
  final faces = [...cardFaces]..shuffle(r);
  final deck = <MemoryCard>[
    for (final f in faces.take(spec.pairs)) ...[
      MemoryCard(f),
      MemoryCard(f),
    ],
  ]..shuffle(r);
  return deck;
}
