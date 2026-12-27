"
I tell who can have given one attribute its value, at the place in the text that a YFormattingReader has reached. `mark` is the one that holds in the newer revision, and `old` the one that held in the older one.

There are two ways to change an attribute, and I follow both:

- Somebody set it. `setters` are the new marks that can reach this place. One that stands in a pair ends with its closer. One without a partner may reach any place behind it. The closer of a pair counts too when no mark in front of it says its value: then it does not set an earlier value again.
- Somebody removed what said something else. `removals` are the marks that did so and are gone in the newer revision. Those from before a range wait in `outerRemovals` until the range ends. Those in `silentRemovals` said what holds here anyway, and count only behind the next mark.

When a pair begins before this place, ends behind it, and changes the value, its client is who did it: see `isCertain`. `isRedundant` says that the value held already before the mark, as when two people set the same.

There can also be somebody whom no mark names. `isMissingMarks` says that something beside my mark was collected, which can have been another mark. `isCrossed` says that two ranges crossed that were set without a network. Then a value can end earlier than anybody wanted.

`passed` has the marks in front of this place, from the last one where the attribute had no value in both revisions. A YFormattingProof reads them to find out whether somebody surely chose the value. `authors` is the YTextComparisonReader, which knows who wrote and who removed a mark.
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
		'isRedundant',
		'old',
		'isMissingMarks',
		'silentRemovals',
		'passed',
		'authors'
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
YFormattingState >> clients [
	"Answer who set the value that holds here."

	^ (setters select: [ :each | self holds: each ] thenCollect: [ :each | each client ]) asSet sorted
]

{ #category : 'private' }
YFormattingState >> differingRemovals [

	^ removals reject: [ :each | self holds: each ]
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
	setters := OrderedCollection new.
	passed := OrderedCollection new.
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

	^ mark isNotNil and: [ mark closer isNotNil and: [ isRedundant not and: [ setters includes: mark ] ] ]
]

{ #category : 'testing' }
YFormattingState >> isCrossed [
	"Answer whether the end of a range holds here although something in front of it still says the old value. Two ranges that were set offline crossed: who wrote that end did not know the other range. Then the value can have changed without anybody who wanted it."

	(mark isNil or: [ mark opener isNil or: [ old isNil or: [ self holds: old ] ] ]) ifTrue: [ ^ false ].
	^ (after includes: old item) or: [ setters anySatisfy: [ :each | (each saysSameAs: old) and: [ after includes: each item ] ] ]
]

{ #category : 'testing' }
YFormattingState >> isInRangeOf: aMark [
	"Answer whether aMark begins a range that ends behind this place."

	^ aMark closer isNotNil and: [ (passed includes: aMark closer) not ]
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
YFormattingState >> isSetInFrontOf: aMark [
	"The end of a range sets a value that a mark in front of it said. Answer whether there is one. When an undo brings back only a part of the marks, there is none, and then the end says it by itself."

	(aMark says: nil) ifTrue: [ ^ true ].
	^ (old isNotNil and: [ old saysSameAs: aMark ]) or: [
		  passed anySatisfy: [ :each | each ~~ aMark and: [ each saysSameAs: aMark ] ] ]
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

	^ (authors deletionOf: aMark item) labels
]

{ #category : 'accessing' }
YFormattingState >> labelsOfWriterOf: aMark [

	^ (authors insertionOf: aMark client) labels
]

{ #category : 'private' }
YFormattingState >> leave: aMark [
	"The range that aMark begins ends here, whether the mark is still there or not."

	{
		setters.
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
	"Where the attribute has no value in both revisions, and every range has ended, the marks in front say nothing about the text behind. Without this a text with many ranges would be read again for each of them."

	(self holdsNothing and: [
		 (old isNil or: [ old says: nil ]) and: [ passed allSatisfy: [ :each | self is: each endedBefore: aMark ] ] ]) ifTrue: [
		passed := OrderedCollection new ].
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
	self pass: aMark.
	(before includes: aMark item) ifTrue: [
			old := aMark.
			isPresent ifTrue: [ self forgetRemovals ] ].
	aMark opener ifNotNil: [ :opener | self leave: opener ].
	isPresent
		ifTrue: [ self readPresent: aMark ]
		ifFalse: [ (isOld not or: [ old == aMark ]) ifTrue: [ self readRemoved: aMark ] ].
	(isOld or: [ aMark opener isNotNil and: [ self isSetInFrontOf: aMark ] ]) ifFalse: [ setters add: aMark ]
]

{ #category : 'reading' }
YFormattingState >> readPresent: aMark [
	"What was removed before a range shows again behind it."

	isRedundant := self holds: aMark.
	mark := aMark.
	removals addAll: silentRemovals.
	silentRemovals := OrderedCollection new.
	(aMark closer isNotNil and: [ isRedundant not ]) ifTrue: [
			outerRemovals at: aMark put: removals.
			removals := OrderedCollection new ].
	aMark opener ifNotNil: [ :opener | removals := (outerRemovals removeKey: opener ifAbsent: [ OrderedCollection new ]) , removals ]
]

{ #category : 'reading' }
YFormattingState >> readRemoved: aMark [
	"The end of a range that is gone counts for the text behind it."

	((self holds: aMark)
		 ifTrue: [ silentRemovals ]
		 ifFalse: [ removals ]) add: aMark
]

{ #category : 'accessing' }
YFormattingState >> removedItems [
	"Answer the items of the marks whose removal can have changed the value."

	| found |
	found := self differingRemovals reject: [ :each | self isCertain and: [ (self isWrittenIntoRange: each) not ] ].
	(self isOldRemoved and: [ (found includes: old) not ]) ifTrue: [ found add: old ].
	^ found collect: [ :each | each item ]
]

{ #category : 'initialization' }
YFormattingState >> setBefore: aSnapshot after: anotherSnapshot authors: aComparisonReader [

	before := aSnapshot.
	after := anotherSnapshot.
	authors := aComparisonReader
]

{ #category : 'testing' }
YFormattingState >> wasOfUse: aMark [
	"Answer whether the text would be different with aMark. It would not when what holds in front of it says the same, or when another mark stands right behind it."

	passed reverseDo: [ :each |
		(each place < aMark place and: [ self isPresent: each ]) ifTrue: [
			^ (each saysSameAs: aMark) not and: [ self isVisible: aMark ] ] ].
	^ self isVisible: aMark
]
