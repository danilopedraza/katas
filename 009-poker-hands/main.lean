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

def count(hand: Hand) (cardValue: Nat) : Nat :=
  hand.cards.toList.countP (fun card => card.value == cardValue)

-- Predicates that never hold together cannot match more cards than there are.
theorem countP_add_le_length_of_disjoint {α : Type} (p q : α → Bool)
    (h : ∀ x, p x = true → q x = false) :
    ∀ (l : List α), l.countP p + l.countP q ≤ l.length
  | [] => by simp
  | a :: l => by
      have ih := countP_add_le_length_of_disjoint p q h l
      have hq_len : List.countP q l ≤ l.length := List.countP_le_length
      simp only [List.length_cons]
      cases hpa : p a with
      | false =>
          rw [List.countP_cons_of_neg (Bool.eq_false_iff.mp hpa)]
          cases hqa : q a with
          | false => rw [List.countP_cons_of_neg (Bool.eq_false_iff.mp hqa)]; omega
          | true => rw [List.countP_cons_of_pos hqa]; omega
      | true =>
          rw [List.countP_cons_of_pos hpa,
            List.countP_cons_of_neg (Bool.eq_false_iff.mp (h a hpa))]
          omega

-- A predicate holding at least twice holds at two different positions.
theorem two_positions_of_two_countP {α : Type} (p : α → Bool) :
    ∀ (l : List α), 2 ≤ l.countP p →
      ∃ (i j : Nat) (hi : i < l.length) (hj : j < l.length),
        i < j ∧ p l[i] = true ∧ p l[j] = true
  | [] => by simp
  | a :: l => by
      intro h
      cases hpa : p a with
      | true =>
          rw [List.countP_cons_of_pos hpa] at h
          obtain ⟨b, hb, pb⟩ := (List.countP_pos_iff (p := p) (l := l)).mp (by omega)
          obtain ⟨j, hj, rfl⟩ := List.getElem_of_mem (l := l) hb
          refine ⟨0, j + 1, by simp, by simp only [List.length_cons]; omega, by omega, ?_, ?_⟩
          · rw [List.getElem_cons_zero a l (by simp)]
            exact hpa
          · rw [List.getElem_cons_succ a l j (by simp only [List.length_cons]; omega)]
            exact pb
      | false =>
          rw [List.countP_cons_of_neg (Bool.eq_false_iff.mp hpa)] at h
          obtain ⟨i, j, hi, hj, hij, hpi, hpj⟩ := two_positions_of_two_countP p l h
          refine ⟨i + 1, j + 1, by simp only [List.length_cons]; omega,
            by simp only [List.length_cons]; omega, by omega, ?_, ?_⟩
          · rw [List.getElem_cons_succ a l i (by simp only [List.length_cons]; omega)]
            exact hpi
          · rw [List.getElem_cons_succ a l j (by simp only [List.length_cons]; omega)]
            exact hpj

-- If some element of the list satisfies the predicate, the search returns one that does.
theorem find?_eq_some_of_mem {α : Type} (p : α → Bool) :
    ∀ (l : List α) (x : α), x ∈ l → p x = true →
      ∃ y, l.find? p = some y ∧ p y = true
  | [], x, hx, _ => by simp at hx
  | a :: l, x, hx, hpx => by
      by_cases hp : p a = true
      · exact ⟨a, by simp [hp], hp⟩
      · obtain ⟨y, hy, hpy⟩ :=
          find?_eq_some_of_mem p l x ((List.mem_cons.mp hx).resolve_left (fun e => hp (e ▸ hpx))) hpx
        exact ⟨y, by simp [hp, hy], hpy⟩

-- In a five-card hand, at most one value can occur four times.
theorem eq_of_count_four (hand : Hand) {a b : Nat}
    (ha : count hand a = 4) (hb : count hand b = 4) : a = b := by
  cases Classical.em (a = b) with
  | inl h => exact h
  | inr hab =>
      exfalso
      have hdis : ∀ c : Card, (c.value == a) = true → (c.value == b) = false := by
        intro c hca
        cases hcb : (c.value == b) with
        | true => exact absurd (beq_iff_eq.mp hcb) (by rw [(beq_iff_eq).mp hca]; exact hab)
        | false => rfl
      have hle := countP_add_le_length_of_disjoint
        (fun c => c.value == a) (fun c => c.value == b) hdis hand.cards.toList
      unfold count at ha hb
      rw [ha, hb, hand.cards.length_toList] at hle
      omega

-- A value occurring at least twice lies on two different cards of the hand.
theorem two_cards_of_count (hand : Hand) (v : Nat) (h : 2 ≤ count hand v) :
    ∃ i j : Fin 5, i < j ∧ hand.cards[i].value = v ∧ hand.cards[j].value = v := by
  obtain ⟨m, n, hm, hn, hmn, hpm, hpn⟩ :=
    two_positions_of_two_countP (p := fun c : Card => c.value == v) hand.cards.toList h
  have hm5 : m < 5 := by rw [← hand.cards.length_toList]; exact hm
  have hn5 : n < 5 := by rw [← hand.cards.length_toList]; exact hn
  refine ⟨⟨m, hm5⟩, ⟨n, hn5⟩, Fin.lt_def.mpr hmn, ?_, ?_⟩
  · show hand.cards[m].value = v
    rw [← Vector.getElem_toList (xs := hand.cards) (i := m)
      (by rw [hand.cards.length_toList]; exact hm5)]
    exact (beq_iff_eq).mp hpm
  · show hand.cards[n].value = v
    rw [← Vector.getElem_toList (xs := hand.cards) (i := n)
      (by rw [hand.cards.length_toList]; exact hn5)]
    exact (beq_iff_eq).mp hpn

def value(hand: Hand) : HandValue :=
  if isStraightFlush hand
  then ⟨HandKind.straightFlush, hand.cards[4].value⟩
  else if let some card := hand.cards.toList.find? (fun card => count hand card.value == 4)
  then ⟨HandKind.fourOfAKind, card.value⟩
  else ⟨HandKind.highCard, hand.cards[4].value⟩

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
  ∀ (hand: Hand) (cardValue: Nat),
    (
      (
        (count hand cardValue) == 4
      ) → (
        (value hand).kind == HandKind.fourOfAKind ∧
        (value hand).value == cardValue
      )
    ) := by
  intro hand cardValue h
  have hc : count hand cardValue = 4 := (beq_iff_eq).mp h
  -- A straight flush has different values at every pair of positions,
  -- so it cannot hold four cards of one value.
  have hnsf : ¬ isStraightFlush hand := by
    intro hsf
    obtain ⟨i, j, hij, hvi, hvj⟩ := two_cards_of_count hand cardValue (by omega)
    have heq := ((hsf i j).2 (Fin.le_of_lt hij))
    rw [hvi, hvj] at heq
    have heq' : cardValue + i.val = cardValue + j.val := (beq_iff_eq).mp heq
    have hlt : i.val < j.val := Fin.lt_def.mp hij
    omega
  -- The search in `value` finds a card, and its value is the four-time value.
  obtain ⟨c, hcm, hcc⟩ :=
    (List.countP_pos_iff (l := hand.cards.toList) (p := fun c : Card => c.value == cardValue)).mp
      (show 0 < count hand cardValue by omega)
  obtain ⟨found, hf, hpf⟩ :=
    find?_eq_some_of_mem (fun c : Card => count hand c.value == 4) hand.cards.toList c hcm
      (by rw [(beq_iff_eq).mp hcc]; exact h)
  have hfv : found.value = cardValue :=
    eq_of_count_four hand ((beq_iff_eq).mp hpf) hc
  simp only [value, hnsf, ite_false, hf]
  constructor
  · decide
  · rw [hfv]
    exact beq_self_eq_true _

def main : IO Unit := IO.println "foo"
