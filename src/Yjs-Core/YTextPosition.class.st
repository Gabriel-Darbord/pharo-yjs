"
I am a place in a YText while it is edited: between the items `left` and `right`, with `index` units before me, where `attributes` hold for what is inserted.

I do the edits, and count as the format does, in UTF-16 units from 0. A YText translates the positions of Pharo for me.

Reference: `YText.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YTextPosition',
	#superclass : 'Object',
	#instVars : [
		'transaction',
		'text',
		'left',
		'right',
		'index',
		'attributes'
	],
	#category : 'Yjs-Core-Types',
	#package : 'Yjs-Core',
	#tag : 'Types'
}

{ #category : 'instance creation' }
YTextPosition class >> in: aText at: anInteger transaction: aTransaction [
	"Answer the place behind anInteger units, with the attributes that hold there."

	^ (self startOf: aText in: aTransaction) advance: anInteger
]

{ #category : 'instance creation' }
YTextPosition class >> near: aText at: anInteger transaction: aTransaction [
	"Answer the same place, but begin the search at a marker. There are only markers in a text without formatting."

	| marker |
	marker := aText markers ifNotNil: [ :markers | markers find: anInteger ].
	marker ifNil: [ ^ self in: aText at: anInteger transaction: aTransaction ].
	^ (self startOf: aText in: aTransaction)
		  moveBefore: marker item index: marker index;
		  advance: anInteger - marker index
]

{ #category : 'instance creation' }
YTextPosition class >> startOf: aText in: aTransaction [
	"Answer the place before everything."

	^ self new setText: aText transaction: aTransaction
]

{ #category : 'moving' }
YTextPosition >> advance: count [
	"Go behind the next count units."

	| rest |
	rest := count.
	[ right isNotNil and: [ rest > 0 ] ] whileTrue: [
			right isVisible ifTrue: [
					self cutAfter: rest.
					rest := rest - right length ].
			self forward ]
]

{ #category : 'accessing' }
YTextPosition >> attributes [
	"Answer a dictionary with the attributes of what stands here."

	^ attributes
]

{ #category : 'private' }
YTextPosition >> beginAttributes: aDictionary [
	"Insert marks for what aDictionary changes. Answer the values that held until here, for the end."

	| before |
	before := OrderedDictionary new.
	aDictionary keysAndValuesDo: [ :key :value |
			| current |
			current := attributes at: key ifAbsent: [ nil ].
			(YValue is: current flatSameAs: value) ifFalse: [
					before at: key put: current.
					self place: (YContentFormat key: key value: value) ] ].
	^ before
]

{ #category : 'moving' }
YTextPosition >> cutAfter: anInteger [
	"Cut the item on my right behind its first anInteger units, if it is longer."

	anInteger < right length ifTrue: [ transaction store structStartingAt: (right id plus: anInteger) in: transaction ]
]

{ #category : 'editing' }
YTextPosition >> delete: count [
	"Delete the next count units."

	| rest attributesBefore start |
	rest := count.
	attributesBefore := attributes copy.
	start := right.
	[ rest > 0 and: [ right isNotNil ] ] whileTrue: [
			right isVisible ifTrue: [
					self cutAfter: rest.
					rest := rest - right length.
					right deleteIn: transaction ].
			self forward ].
	start ifNotNil: [
			(YTextCleaner in: transaction)
				cleanGapFrom: start
				current: right
				attributesBefore: attributesBefore
				attributes: attributes ].
	text markers ifNotNil: [ :markers | markers shiftFrom: index by: rest - count ]
]

{ #category : 'private' }
YTextPosition >> endAttributes: aDictionary [
	"Insert marks that bring back the values in aDictionary, as far as there are none."

	[
	right isNotNil and: [ right isDeleted or: [ right content isFormat and: [ right content isIn: aDictionary ifAbsent: false ] ] ] ]
		whileTrue: [
				right isDeleted ifFalse: [ aDictionary removeKey: right content key ].
				self forward ].
	aDictionary keysAndValuesDo: [ :key :value | self place: (YContentFormat key: key value: value) ]
]

{ #category : 'editing' }
YTextPosition >> format: count attributes: aDictionary [
	"Give the next count units these attributes. Behind the end of the text come line ends."

	| before rest |
	self passAttributes: aDictionary.
	before := self beginAttributes: aDictionary.
	rest := self format: count attributes: aDictionary before: before.
	rest > 0 ifTrue: [ self place: (YContentString units: (String new: rest withAll: Character lf)) ].
	self endAttributes: before
]

{ #category : 'private' }
YTextPosition >> format: count attributes: aDictionary before: before [
	"Go through the next count units and take away the marks for the same attributes. Marks right behind them go too, as long as `before` waits for an end. Answer the number of units that are missing."

	| rest |
	rest := count.
	[ right isNotNil and: [ rest > 0 or: [ before isNotEmpty and: [ right isDeleted or: [ right content isFormat ] ] ] ] ]
		whileTrue: [
				right isDeleted ifFalse: [
						right content isFormat
							ifTrue: [ (self replaceFormatWith: aDictionary before: before mayGoOn: rest > 0) ifFalse: [ ^ rest ] ]
							ifFalse: [
									self cutAfter: rest.
									rest := rest - right length ] ].
				self forward ].
	^ rest
]

{ #category : 'moving' }
YTextPosition >> forward [
	"Go behind the item on my right."

	right isDeleted ifFalse: [
			right content isFormat
				ifTrue: [ right content applyTo: attributes ]
				ifFalse: [ index := index + right length ] ].
	left := right.
	right := right right
]

{ #category : 'accessing' }
YTextPosition >> index [

	^ index
]

{ #category : 'editing' }
YTextPosition >> insert: anObject attributes: aDictionary [
	"Insert a string, a shared type or another object, with these attributes and no others."

	self insertContent: (text contentFor: anObject) attributes: aDictionary
]

{ #category : 'editing' }
YTextPosition >> insertContent: aContent attributes: aDictionary [

	| given before |
	given := aDictionary copy.
	attributes keysDo: [ :key | given at: key ifAbsentPut: [ nil ] ].
	given := YValue sortKeys: given.
	self passAttributes: given.
	before := self beginAttributes: given.
	text markers ifNotNil: [ :markers | markers shiftFrom: index by: aContent length ].
	self place: aContent.
	self endAttributes: before
]

{ #category : 'accessing' }
YTextPosition >> left [

	^ left
]

{ #category : 'initialization' }
YTextPosition >> moveBefore: anItem index: anInteger [

	left := anItem left.
	right := anItem.
	index := anInteger
]

{ #category : 'moving' }
YTextPosition >> passAttributes: aDictionary [
	"Go behind the marks that say what aDictionary says anyway."

	[ right isNotNil and: [ right isDeleted or: [ right content isFormat and: [ right content isIn: aDictionary ] ] ] ] whileTrue: [
		self forward ]
]

{ #category : 'private' }
YTextPosition >> place: aContent [
	"Insert aContent here, and go behind it."

	right := text
		         addItemWith: aContent
		         left: left
		         right: right
		         key: nil
		         in: transaction.
	self forward
]

{ #category : 'private' }
YTextPosition >> replaceFormatWith: aDictionary before: before mayGoOn: aBoolean [
	"The mark on my right may be for an attribute that is set anew. Answer false when the new formatting ends before it."

	| key |
	key := right content key.
	(aDictionary includesKey: key) ifFalse: [ ^ true ].
	(right content isIn: aDictionary)
		ifTrue: [ before removeKey: key ifAbsent: [ ] ]
		ifFalse: [
				aBoolean ifFalse: [ ^ false ].
				before at: key put: right content value ].
	right deleteIn: transaction.
	^ true
]

{ #category : 'accessing' }
YTextPosition >> right [

	^ right
]

{ #category : 'initialization' }
YTextPosition >> setText: aText transaction: aTransaction [

	text := aText.
	transaction := aTransaction.
	right := aText start.
	index := 0.
	attributes := OrderedDictionary new
]

{ #category : 'accessing' }
YTextPosition >> unitsForNext: count [
	"Answer how many units the next count characters take. Behind the end a character counts as one."

	| units rest item |
	text hasPairs ifFalse: [ ^ count ].
	units := 0.
	rest := count.
	item := right.
	[ rest = 0 or: [ item isNil ] ] whileFalse: [
			item isVisible ifTrue: [
					rest < item characterLength ifTrue: [ ^ units + (item content unitsForCharacters: rest) ].
					units := units + item length.
					rest := rest - item characterLength ].
			item := item right ].
	^ units + rest
]
