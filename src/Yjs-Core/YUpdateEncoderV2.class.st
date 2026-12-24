"
I write version 2 of the format. Each kind of number has a column of its own, where runs take little room, and all the texts are one text. A document with a long history takes far less room than in version 1.

Yjs numbers the keys of attributes so that a repeated one could be written once, but never does so, and writes each again. The bytes must be the same, so I do as Yjs does.

Reference: `UpdateEncoder.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YUpdateEncoderV2',
	#superclass : 'YUpdateEncoder',
	#instVars : [
		'keyClock',
		'keyClocks',
		'clients',
		'leftClocks',
		'rightClocks',
		'infos',
		'texts',
		'parentInfos',
		'typeRefs',
		'lengths',
		'deleteClock'
	],
	#category : 'Yjs-Core-Encoding',
	#package : 'Yjs-Core',
	#tag : 'Encoding'
}

{ #category : 'accessing' }
YUpdateEncoderV2 class >> decoderClass [

	^ YUpdateDecoderV2
]

{ #category : 'instance creation' }
YUpdateEncoderV2 class >> restOf: aBlock [
	"Answer the bytes that aBlock writes beside the columns. A snapshot has no columns."

	| encoder |
	encoder := self new.
	aBlock value: encoder.
	^ encoder restContents
]

{ #category : 'accessing' }
YUpdateEncoderV2 >> contents [
	"The first byte is reserved for a later version of the format."

	^ YWriter streamContents: [ :writer |
			  writer writeByte: 0.
			  {
				  keyClocks.
				  clients.
				  leftClocks.
				  rightClocks.
				  infos.
				  texts.
				  parentInfos.
				  typeRefs.
				  lengths } do: [ :column | writer writeBytes: column contents ].
			  writer writeAll: rest contents ]
]

{ #category : 'initialization' }
YUpdateEncoderV2 >> initialize [

	super initialize.
	keyClock := 0.
	deleteClock := 0.
	keyClocks := YDifferenceRunWriter new.
	clients := YUintRunWriter new.
	leftClocks := YDifferenceRunWriter new.
	rightClocks := YDifferenceRunWriter new.
	infos := YByteRunWriter new.
	texts := YTextColumnWriter new.
	parentInfos := YByteRunWriter new.
	typeRefs := YUintRunWriter new.
	lengths := YUintRunWriter new
]

{ #category : 'writing deletions' }
YUpdateEncoderV2 >> resetDeleteClock [

	deleteClock := 0
]

{ #category : 'accessing' }
YUpdateEncoderV2 >> restContents [

	^ rest contents
]

{ #category : 'writing' }
YUpdateEncoderV2 >> writeClient: anInteger [

	clients nextPut: anInteger
]

{ #category : 'writing deletions' }
YUpdateEncoderV2 >> writeDeleteClock: aClock length: aLength [
	"Write the distance from the range before, and the length less one, as no range is empty."

	rest
		writeUint: aClock - deleteClock;
		writeUint: aLength - 1.
	deleteClock := aClock + aLength
]

{ #category : 'writing' }
YUpdateEncoderV2 >> writeInfo: aByte [

	infos nextPut: aByte
]

{ #category : 'writing' }
YUpdateEncoderV2 >> writeJson: aValue [

	rest writeAny: aValue
]

{ #category : 'writing' }
YUpdateEncoderV2 >> writeKey: aString [
	"Every key gets a new number, also one that was written before. See my comment."

	keyClocks nextPut: keyClock.
	keyClock := keyClock + 1.
	self writeName: aString
]

{ #category : 'writing' }
YUpdateEncoderV2 >> writeLeftId: anId [

	clients nextPut: anId client.
	leftClocks nextPut: anId clock
]

{ #category : 'writing' }
YUpdateEncoderV2 >> writeLength: anInteger [

	lengths nextPut: anInteger
]

{ #category : 'writing' }
YUpdateEncoderV2 >> writeParentIsRoot: aBoolean [

	parentInfos nextPut: (aBoolean
			 ifTrue: [ 1 ]
			 ifFalse: [ 0 ])
]

{ #category : 'writing' }
YUpdateEncoderV2 >> writeRightId: anId [

	clients nextPut: anId client.
	rightClocks nextPut: anId clock
]

{ #category : 'writing' }
YUpdateEncoderV2 >> writeTypeRef: anInteger [

	typeRefs nextPut: anInteger
]

{ #category : 'writing' }
YUpdateEncoderV2 >> writeUnits: units [

	texts nextPut: units
]
