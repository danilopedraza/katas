inductive Suit where
  | clubs
  | diamonds
  | hearts
  | spades
  deriving Ord
  deriving instance BEq for Suit

structure Card where
  value: Nat
  suit: Suit
  value_restricted: 2 ≤ value ∧ value ≤ 14
  deriving Ord

instance : LE Card := leOfOrd

inductive HandKind where
  | highCard
  | pair
  | twoPairs
  | threeOfAKind
  | straight
  | flush
  | fullHouse
  | fourOfAKind
  | straightFlush
  deriving Ord
  deriving instance BEq for HandKind

structure HandValue where
  kind: HandKind
  value: Nat
  deriving Ord

structure Hand where
  cards: Vector Card 5
  sorted: ∀ (i j : Fin 5), i ≤ j → cards[i] ≤ cards[j]

def isStraightFlush(hand: Hand) : Prop :=
  ∀ (i j : Fin 5),
    hand.cards[i].suit == hand.cards[j].suit ∧
    (i ≤ j → hand.cards[j].value + i == hand.cards[i].value + j)

instance (hand: Hand) : Decidable (isStraightFlush hand) := by
  unfold isStraightFlush
  infer_instance

def value(hand: Hand) : HandValue :=
  if isStraightFlush hand
  then ⟨HandKind.straightFlush, hand.cards[4].value⟩
  else ⟨HandKind.highCard, hand.cards[4].value⟩

def count(hand: Hand) (cardValue: Nat) : Nat :=
  hand.cards.toList.countP (fun card => card.value == cardValue)

theorem straight_flush :
  ∀ (hand : Hand),
    (
      ∀ (i j : Fin 5),
        hand.cards[i].suit == hand.cards[j].suit ∧
        (i ≤ j → hand.cards[j].value + i == hand.cards[i].value + j)
    ) → (
      (value hand).kind == HandKind.straightFlush ∧
      (value hand).value == hand.cards[4].value
    ) := by
  intro hand h
  have h' : isStraightFlush hand := h
  simp only [value, h', ite_true]
  constructor
  · decide
  · exact beq_self_eq_true _

theorem four_of_a_kind :
  ∀ (hand: Hand) (cardValue: Nat) (lb: 2 ≤ cardValue) (ub: cardValue ≤ 14),
    (
      (
        (count hand cardValue) == 4
      ) → (
        (value hand).kind == HandKind.fourOfAKind ∧
        (value hand).value == cardValue
      )
    ) := by sorry

def main : IO Unit := IO.println "foo"
