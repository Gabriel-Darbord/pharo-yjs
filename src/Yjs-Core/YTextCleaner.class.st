"
I delete the formatting marks of a YText that have no effect any more.

A YText holds its formatting as marks between the characters: from here on bold is true, from here on it is not. When people format and delete at the same time, marks stay behind that others make superfluous. Each copy of the document removes them after it received changes. Deleting the same mark twice does no harm.

Reference: `YText.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YTextCleaner',
	#superclass : 'Object',
	#instVars : [
		'transaction',
		'cleaned'
	],
	#category : 'Yjs-Core-Types',
	#package : 'Yjs-Core',
	#tag : 'Types'
}

{ #category : 'cleaning' }
YTextCleaner class >> clean: aText [
	"Delete all marks of aText that have no effect. Answer how many there were."

	^ aText document transact: [ :current | (self in: current) clean: aText ]
]

{ #category : 'cleaning' }
YTextCleaner class >> cleanAfter: aTransaction [
	"Clean the texts that others changed in aTransaction."

	aTransaction document transact: [ :current | (self in: current) cleanAfter: aTransaction ]
]

{ #category : 'evaluating' }
YTextCleaner class >> in: aTransaction [

	^ self new setTransaction: aTransaction
]

{ #category : 'cleaning' }
YTextCleaner >> clean: aText [

	| start attributes attributesBefore count |
	count := 0.
	start := aText start.
	attributes := OrderedDictionary new.
	attributesBefore := OrderedDictionary new.
	aText itemsDo: [ :each |
			each isDeleted ifFalse: [
					each content isFormat
						ifTrue: [ each content applyTo: attributes ]
						ifFalse: [
								count := count + (self
									          cleanGapFrom: start
									          current: each
									          attributesBefore: attributesBefore
									          attributes: attributes).
								attributesBefore := attributes copy.
								start := each ] ] ].
	^ count
]

{ #category : 'cleaning' }
YTextCleaner >> cleanAfter: aTransaction [
	"A text with new marks, or marks that are deleted, is cleaned as a whole. Where only other things were deleted it is enough to look around them."

	| texts |
	texts := self textsWithNewMarksIn: aTransaction.
	aTransaction structsIn: aTransaction deleteSet do: [ :each |
			(each isItem and: [ each parent hasFormatting and: [ (texts includesKey: each parent) not ] ]) ifTrue: [
					each content isFormat
						ifTrue: [ texts at: each parent put: true ]
						ifFalse: [ self cleanGapAround: each ] ] ].
	texts keysDo: [ :each | self clean: each ]
]

{ #category : 'cleaning' }
YTextCleaner >> cleanGapAround: anItem [
	"anItem was deleted. In the gap that it leaves the last mark for each attribute is enough. One walk through the gap does it for all the items in it: a walk for each of them would take the square of the time where much was deleted."

	| item keys |
	(cleaned includes: anItem) ifTrue: [ ^ self ].
	item := anItem.
	[ item right isNotNil and: [ item right isVisible not ] ] whileTrue: [ item := item right ].
	keys := Set new.
	[ item isNil or: [ item isVisible ] ] whileFalse: [
			cleaned add: item.
			(item isDeleted not and: [ item content isFormat ]) ifTrue: [
					(keys includes: item content key)
						ifTrue: [ item deleteIn: transaction ]
						ifFalse: [ keys add: item content key ] ].
			item := item left ]
]

{ #category : 'cleaning' }
YTextCleaner >> cleanGapFrom: aStart current: aCurrent attributesBefore: attributesBefore attributes: attributes [
	"Between aStart and the next thing to see are only marks and deleted items. Delete the marks that another one behind them overrules, and those that change nothing. Whoever edits stands at aCurrent, and attributes is what holds there. Answer how many marks went."

	| lastFormats end item count isBeforeCurrent |
	lastFormats := Dictionary new.
	end := aStart.
	[ end isNil or: [ end isVisible ] ] whileFalse: [
			(end isDeleted not and: [ end content isFormat ]) ifTrue: [ lastFormats at: end content key put: end content ].
			end := end right ].
	count := 0.
	isBeforeCurrent := true.
	item := aStart.
	[ item == end ] whileFalse: [
			item == aCurrent ifTrue: [ isBeforeCurrent := false ].
			(item isDeleted not and: [ item content isFormat ]) ifTrue: [
					| format before |
					format := item content.
					before := attributesBefore at: format key ifAbsent: [ nil ].
					((lastFormats at: format key) == format and: [ (YValue is: before sameAs: format value) not ])
						ifTrue: [ isBeforeCurrent ifTrue: [ format applyTo: attributes ] ]
						ifFalse: [
								item deleteIn: transaction.
								count := count + 1.
								isBeforeCurrent ifTrue: [ self takeBack: format in: attributes before: before ] ] ].
			item := item right ].
	^ count
]

{ #category : 'initialization' }
YTextCleaner >> initialize [

	super initialize.
	cleaned := IdentitySet new
]

{ #category : 'initialization' }
YTextCleaner >> setTransaction: aTransaction [

	transaction := aTransaction
]

{ #category : 'private' }
YTextCleaner >> takeBack: aFormat in: attributes before: aValue [
	"aFormat is gone: what held before it holds again."

	((YValue is: (attributes at: aFormat key ifAbsent: [ nil ]) sameAs: aFormat value) and: [
		 (YValue is: aValue sameAs: aFormat value) not ]) ifFalse: [ ^ self ].
	aValue ifNil: [ attributes removeKey: aFormat key ifAbsent: [ ] ] ifNotNil: [ attributes at: aFormat key put: aValue ]
]

{ #category : 'private' }
YTextCleaner >> textsWithNewMarksIn: aTransaction [
	"Answer a dictionary whose keys are the texts. It keeps their order, which decides who is told first."

	| texts |
	texts := OrderedIdentityDictionary new.
	aTransaction addedStructsDo: [ :each |
		(each isItem and: [ each isDeleted not and: [ each content isFormat ] ]) ifTrue: [ texts at: each parent put: true ] ].
	^ texts
]
