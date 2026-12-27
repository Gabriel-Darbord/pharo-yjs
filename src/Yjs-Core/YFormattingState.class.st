"
I tell who can have given one attribute its value, at the place in the text that a YFormattingReader has reached. `mark` is the one that holds in the newer revision, and `old` the one that held in the older one.

There are two ways to change an attribute, and I follow both:

- Somebody set it. `setters` are the new marks that can reach this place, kept by the hash of their value. One that stands in a pair ends with its closer. One without a partner may reach any place behind it. The closer of a pair counts too when no mark in front of it says its value: then it does not set an earlier value again.
- Somebody removed what said something else. `removals` are the marks that did so and are gone in the newer revision. Those from before a range wait in `outerRemovals` until the range ends. Those in `silentRemovals` said what holds here anyway, and count only behind the next mark.

When a pair begins before this place, ends behind it, and changes the value, its client is who did it: see `isCertain`.

There can also be somebody whom no mark names. `isMissingMarks` says that something beside my mark was collected, which can have been another mark. `isCrossed` says that two ranges crossed that were set without a network. Then a value can end earlier than anybody wanted.

`passed` has the marks in front of this place that still say something about it. A YFormattingProof reads them to find out whether somebody surely chose the value. `isShortened` says that there were too many, and that the first ones are missing. `authors` is the YTextComparisonReader, which knows who wrote and who removed a mark.

A comparison asks me again at each place that changed. So I must not keep all marks from the beginning of the text: what I keep depends on the ranges that are open here, and on how many people changed the attribute.
"
Class {
	#name : 'YFormattingState',
	#superclass : 'Object',
	#instVars : [
		'before',
		'after',
		'mark',
		'setters',
		'removals',
		'outerRemovals',
		'old',
		'isMissingMarks',
		'silentRemovals',
		'passed',
		'authors',
		'isShortened'
	],
	#category : 'Yjs-Core-History',
	#package : 'Yjs-Core',
	#tag : 'History'
}

{ #category : 'instance creation' }
YFormattingState class >> before: aSnapshot after: anotherSnapshot authors: aComparisonReader [
	"aComparisonReader knows who wrote and who removed an item."

	^ self new setBefore: aSnapshot after: anotherSnapshot authors: aComparisonReader
]

{ #category : 'accessing' }
YFormattingState class >> maximumPassed [
	"Answer how many marks in front of a place I keep. The marks close to the place decide nearly always, and a small number keeps each question quick."

	^ 40
]

{ #category : 'private' }
YFormattingState >> addRemoval: aMark to: aCollection [
	"A mark that begins a range stays until the range ends."

	aCollection add: aMark.
	aMark closer ifNotNil: [ ^ self ].
	self forgetMostOf: (aCollection select: [ :each | each closer isNil and: [ self is: each removedLike: aMark ] ]) in: aCollection
]

{ #category : 'private' }
YFormattingState >> addSetter: aMark [
	"Those that say the same are kept together, so that nobody has to look at all of them for one place. One mark without a range is enough for each client."

	| same |
	same := setters at: aMark valueHash ifAbsentPut: [ OrderedCollection new ].
	aMark closer ifNil: [
			same removeAllSuchThat: [ :each |
					each closer isNil and: [
						each client = aMark client and: [ (each saysSameAs: aMark) and: [ (self isPresent: each) = (self isPresent: aMark) ] ] ] ] ].
	same add: aMark
]

{ #category : 'accessing' }
YFormattingState >> clients [
	"Answer who set the value that holds here."

	^ ((self settersLike: mark) collect: [ :each | each client ]) asSet sorted
]

{ #category : 'private' }
YFormattingState >> differingRemovals [

	^ removals reject: [ :each | self holds: each ]
]

{ #category : 'private' }
YFormattingState >> forgetMostOf: similar in: aCollection [
	"One client wrote the similar marks, and the same people removed them. Two of them are enough: the last one, and the last one that says something else. Whatever holds behind them, one of the two differs from it."

	| last other |
	similar size > 2 ifFalse: [ ^ self ].
	last := similar detectMax: [ :each | each clock ].
	other := (similar reject: [ :each | each saysSameAs: last ]) detectMax: [ :each | each clock ].
	similar do: [ :each | (each == last or: [ each == other ]) ifFalse: [ aCollection remove: each ] ]
]

{ #category : 'private' }
YFormattingState >> forgetPassed [

	passed := OrderedCollection new.
	isShortened := false
]

{ #category : 'private' }
YFormattingState >> forgetPassedBefore: aMark [
	"In a text with a value everywhere, there is no place where I can forget all marks. So I forget those that say nothing new: ranges that have ended, and most of the marks that the same people removed. When this is not enough, the first marks go too. Then half of the room is free, and I need not do this for each mark."

	| removed tooMany |
	passed := passed reject: [ :each | self isRangeOf: each doneBefore: aMark ].
	removed := passed select: [ :each | each ~~ old and: [ self isJustRemoved: each ] ].
	(removed groupedBy: [ :each |
			 {
				 each client.
				 (self isNew: each).
				 (self labelsOfRemoverOf: each) } ]) valuesDo: [ :those | self forgetMostOf: those in: passed ].
	tooMany := passed size - (self class maximumPassed // 2).
	tooMany > 0 ifFalse: [ ^ self ].
	passed removeFirst: tooMany.
	isShortened := true
]

{ #category : 'private' }
YFormattingState >> forgetRemovals [
	"A mark that both revisions have says the same in both. What was removed in front of it changes nothing behind it."

	removals := OrderedCollection new.
	silentRemovals := OrderedCollection new.
	outerRemovals := IdentityDictionary new
]

{ #category : 'testing' }
YFormattingState >> holds: aMark [
	"Answer whether aMark says what holds here anyway."

	^ mark ifNil: [ aMark says: nil ] ifNotNil: [ mark saysSameAs: aMark ]
]

{ #category : 'testing' }
YFormattingState >> holdsNothing [
	"Answer whether the attribute has no value here in the newer revision."

	^ mark isNil or: [ mark says: nil ]
]

{ #category : 'initialization' }
YFormattingState >> initialize [

	super initialize.
	self forgetRemovals.
	self forgetPassed.
	setters := Dictionary new.
	isMissingMarks := false
]

{ #category : 'testing' }
YFormattingState >> is: aMark endedBefore: anotherMark [
	"When somebody removed only the end of a range, the range went on behind it."

	aMark closer ifNil: [ ^ true ].
	aMark closer place < anotherMark place ifFalse: [ ^ false ].
	(self isPresent: aMark closer) ifTrue: [ ^ true ].
	^ (self isPresent: aMark) not and: [ (self labelsOfRemoverOf: aMark) = (self labelsOfRemoverOf: aMark closer) ]
]

{ #category : 'testing' }
YFormattingState >> is: aMark removedLike: anotherMark [
	"Answer whether the same client wrote the marks, and the same people removed them."

	^ aMark client = anotherMark client and: [ (self labelsOfRemoverOf: aMark) = (self labelsOfRemoverOf: anotherMark) ]
]

{ #category : 'testing' }
YFormattingState >> isBesideRemovedText: aMark [
	"Who removes text also removes marks that have no text any more. That says nothing about formatting."

	^ {
		  [ :each | each left ].
		  [ :each | each right ] } anySatisfy: [ :next |
			  | item |
			  item := next value: aMark item.
			  [ item isNil or: [ item isCountable or: [ item content isCollected ] ] ] whileFalse: [ item := next value: item ].
			  item isNotNil and: [ (after includes: item) not ] ]
]

{ #category : 'testing' }
YFormattingState >> isCertain [
	"Answer whether the mark that holds was set for a range with this place in it."

	^ mark isNotNil and: [ mark closer isNotNil and: [ mark isRedundant not and: [ (self settersLike: mark) includes: mark ] ] ]
]

{ #category : 'testing' }
YFormattingState >> isCrossed [
	"Answer whether the end of a range holds here although something in front of it still says the old value. Two ranges that were set offline crossed: who wrote that end did not know the other range. Then the value can have changed without anybody who wanted it."

	(mark isNil or: [ mark opener isNil or: [ old isNil or: [ self holds: old ] ] ]) ifTrue: [ ^ false ].
	^ (self isPresent: old) or: [ (self settersLike: old) anySatisfy: [ :each | self isPresent: each ] ]
]

{ #category : 'testing' }
YFormattingState >> isInRangeOf: aMark [
	"Answer whether aMark begins a range that ends behind this place."

	^ aMark closer isNotNil and: [ (passed includes: aMark closer) not ]
]

{ #category : 'testing' }
YFormattingState >> isJustRemoved: aMark [
	"Answer whether aMark says only who removed it. A new one that belongs to a pair also says where a range began or ended."

	^ (self isPresent: aMark) not and: [ aMark isPaired not or: [ (self isNew: aMark) not ] ]
]

{ #category : 'testing' }
YFormattingState >> isMissingMarks [

	^ isMissingMarks
]

{ #category : 'accessing' }
YFormattingState >> isMissingMarks: aBoolean [

	isMissingMarks := aBoolean
]

{ #category : 'testing' }
YFormattingState >> isNew: aMark [

	^ (before knows: aMark item) not
]

{ #category : 'testing' }
YFormattingState >> isOldRemoved [

	(old isNil or: [ after includes: old item ]) ifTrue: [ ^ false ].
	^ self isCertain not or: [ old place < mark place ]
]

{ #category : 'testing' }
YFormattingState >> isPresent: aMark [

	^ after includes: aMark item
]

{ #category : 'testing' }
YFormattingState >> isRangeOf: aMark doneBefore: anotherMark [
	"Answer whether aMark belongs to a range that has ended, and gives the value here in neither of the revisions."

	| opener |
	opener := aMark opener ifNil: [ aMark ].
	opener closer ifNil: [ ^ false ].
	({
		 mark.
		 old } includesAny: {
			 opener.
			 opener closer }) ifTrue: [ ^ false ].
	^ self is: opener endedBefore: anotherMark
]

{ #category : 'testing' }
YFormattingState >> isSetInFrontOf: aMark [
	"The end of a range sets a value that a mark in front of it said. Answer whether there is one. When an undo brings back only a part of the marks, there is none, and then the end says it by itself."

	(aMark says: nil) ifTrue: [ ^ true ].
	^ (old isNotNil and: [ old saysSameAs: aMark ]) or: [
		  passed anySatisfy: [ :each | each ~~ aMark and: [ each saysSameAs: aMark ] ] ]
]

{ #category : 'testing' }
YFormattingState >> isShortened [
	"Answer whether there were more marks in front of this place than I keep."

	^ isShortened
]

{ #category : 'testing' }
YFormattingState >> isVisible: aMark [
	"Answer whether some text of the newer revision stands between aMark and the next mark of the attribute."

	| item |
	item := aMark item right.
	[ item isNil or: [ item isCountable and: [ after includes: item ] ] ] whileFalse: [
			(item content isFormat and: [ item content key = aMark key and: [ after includes: item ] ]) ifTrue: [ ^ false ].
			item := item right ].
	^ true
]

{ #category : 'testing' }
YFormattingState >> isWrittenIntoRange: aMark [
	"Who set a range removed the marks in it. But one that the same client wrote after the range was still there."

	^ aMark client = mark client and: [ aMark clock > mark clock ]
]

{ #category : 'accessing' }
YFormattingState >> labelsOfRemoverOf: aMark [

	^ aMark removersIn: authors
]

{ #category : 'accessing' }
YFormattingState >> labelsOfRemovers [
	"Answer the labels of those whose removal of a mark can have changed the value: one Array for each group of people who removed the same marks."

	| found |
	found := self differingRemovals.
	self isCertain ifTrue: [ found := found select: [ :each | self isWrittenIntoRange: each ] ].
	self isOldRemoved ifTrue: [ found add: old ].
	^ (found collect: [ :each | self labelsOfRemoverOf: each ]) removeDuplicates
]

{ #category : 'accessing' }
YFormattingState >> labelsOfWriterOf: aMark [

	^ (authors insertionOf: aMark client) labels
]

{ #category : 'private' }
YFormattingState >> leave: aMark [
	"The range that aMark begins ends here, whether the mark is still there or not."

	setters at: aMark valueHash ifPresent: [ :same | same remove: aMark ifAbsent: [ ] ].
	{
		removals.
		silentRemovals } , outerRemovals values do: [ :each | each remove: aMark ifAbsent: [ ] ]
]

{ #category : 'accessing' }
YFormattingState >> mark [
	"Answer the mark that holds here in the newer revision, or nil."

	^ mark
]

{ #category : 'accessing' }
YFormattingState >> oldItemInRange [
	"Answer the item of the mark that held here in the older revision, when it is gone and stood in the range that holds here now. Most often who set the range removed it. Answer nil when there is none."

	^ (old isNotNil and: [ self isCertain and: [ mark place < old place and: [ (after includes: old item) not ] ] ]) ifTrue: [
		  old item ]
]

{ #category : 'reading' }
YFormattingState >> pass: aMark [
	"Where the attribute has no value in both revisions, and every range has ended, the marks in front say nothing about the text behind."

	(self holdsNothing and: [
		 (old isNil or: [ old says: nil ]) and: [ passed allSatisfy: [ :each | self is: each endedBefore: aMark ] ] ])
		ifTrue: [ self forgetPassed ]
		ifFalse: [ passed size < self class maximumPassed ifFalse: [ self forgetPassedBefore: aMark ] ].
	((self isNew: aMark) or: [ before includes: aMark item ]) ifTrue: [ passed add: aMark ]
]

{ #category : 'accessing' }
YFormattingState >> passed [
	"Answer the marks in front of this place that can say something about it. Those that were gone already in the older revision are not among them."

	^ passed
]

{ #category : 'reading' }
YFormattingState >> read: aMark [

	| isOld isPresent |
	isOld := before knows: aMark item.
	isPresent := after includes: aMark item.
	aMark isRedundant: (self holds: aMark).
	self pass: aMark.
	(before includes: aMark item) ifTrue: [
			old := aMark.
			isPresent ifTrue: [ self forgetRemovals ] ].
	aMark opener ifNotNil: [ :opener | self leave: opener ].
	isPresent
		ifTrue: [ self readPresent: aMark ]
		ifFalse: [ (isOld not or: [ old == aMark ]) ifTrue: [ self readRemoved: aMark ] ].
	(isOld or: [ aMark opener isNotNil and: [ self isSetInFrontOf: aMark ] ]) ifFalse: [ self addSetter: aMark ]
]

{ #category : 'reading' }
YFormattingState >> readPresent: aMark [
	"What was removed before a range shows again behind it."

	| inner |
	mark := aMark.
	silentRemovals do: [ :each | self addRemoval: each to: removals ].
	silentRemovals := OrderedCollection new.
	(aMark closer isNotNil and: [ aMark isRedundant not ]) ifTrue: [
			outerRemovals at: aMark put: removals.
			removals := OrderedCollection new ].
	(outerRemovals includesKey: aMark opener) ifFalse: [ ^ self ].
	inner := removals.
	removals := outerRemovals removeKey: aMark opener.
	inner do: [ :each | self addRemoval: each to: removals ]
]

{ #category : 'reading' }
YFormattingState >> readRemoved: aMark [
	"The end of a range that is gone counts for the text behind it."

	self addRemoval: aMark to: (aMark isRedundant
			 ifTrue: [ silentRemovals ]
			 ifFalse: [ removals ])
]

{ #category : 'initialization' }
YFormattingState >> setBefore: aSnapshot after: anotherSnapshot authors: aComparisonReader [

	before := aSnapshot.
	after := anotherSnapshot.
	authors := aComparisonReader
]

{ #category : 'private' }
YFormattingState >> settersLike: aMark [
	"Answer the setters that say the same as aMark, or no value when aMark is nil."

	aMark ifNil: [ ^ (setters at: (YValue flatHashOf: nil) ifAbsent: [ #(  ) ]) select: [ :each | each says: nil ] ].
	^ (setters at: aMark valueHash ifAbsent: [ #(  ) ]) select: [ :each | each saysSameAs: aMark ]
]

{ #category : 'testing' }
YFormattingState >> wasOfUse: aMark [
	"Answer whether the text would be different with aMark. It would not when its value held already in front of it, or when another mark stands right behind it."

	^ aMark isRedundant not and: [ self isVisible: aMark ]
]
