"
I read version 2 of the format. See YUpdateEncoderV2.

Reference: `UpdateDecoder.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YUpdateDecoderV2',
	#superclass : 'YUpdateDecoder',
	#instVars : [
		'keys',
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

{ #category : 'instance creation' }
YUpdateDecoderV2 class >> onRest: aByteArray [
	"Answer an instance for bytes that have no columns."

	^ self new setRest: (YReader on: aByteArray)
]

{ #category : 'reading' }
YUpdateDecoderV2 >> readClient [

	^ clients next
]

{ #category : 'reading deletions' }
YUpdateDecoderV2 >> readDeleteClock [

	^ deleteClock := deleteClock + rest readUint
]

{ #category : 'reading deletions' }
YUpdateDecoderV2 >> readDeleteLength [

	| length |
	length := rest readUint + 1.
	deleteClock := deleteClock + length.
	^ length
]

{ #category : 'reading' }
YUpdateDecoderV2 >> readInfo [

	^ infos next
]

{ #category : 'reading' }
YUpdateDecoderV2 >> readJson [

	^ rest readAny
]

{ #category : 'reading' }
YUpdateDecoderV2 >> readKey [
	"A key that was read before may be meant by its number, although Yjs writes every key again."

	| keyClock |
	keyClock := keyClocks next.
	keyClock < keys size ifTrue: [ ^ keys at: keyClock + 1 ].
	^ keys add: self readName
]

{ #category : 'reading' }
YUpdateDecoderV2 >> readLeftId [

	^ YId client: clients next clock: leftClocks next
]

{ #category : 'reading' }
YUpdateDecoderV2 >> readLength [

	^ lengths next
]

{ #category : 'reading' }
YUpdateDecoderV2 >> readName [

	^ YUtf16 stringFrom: texts next
]

{ #category : 'reading' }
YUpdateDecoderV2 >> readParentIsRoot [

	^ parentInfos next = 1
]

{ #category : 'reading' }
YUpdateDecoderV2 >> readRightId [

	^ YId client: clients next clock: rightClocks next
]

{ #category : 'reading' }
YUpdateDecoderV2 >> readTypeRef [

	^ typeRefs next
]

{ #category : 'reading' }
YUpdateDecoderV2 >> readUnits [

	^ texts next
]

{ #category : 'reading deletions' }
YUpdateDecoderV2 >> resetDeleteClock [

	deleteClock := 0
]

{ #category : 'initialization' }
YUpdateDecoderV2 >> setReader: aReader [
	"The first number is reserved for a later version of the format."

	super setReader: aReader.
	keys := OrderedCollection new.
	deleteClock := 0.
	rest readUint.
	keyClocks := YDifferenceRunReader on: rest readSection.
	clients := YUintRunReader on: rest readSection.
	leftClocks := YDifferenceRunReader on: rest readSection.
	rightClocks := YDifferenceRunReader on: rest readSection.
	infos := YByteRunReader on: rest readSection.
	texts := YTextColumnReader on: rest readSection.
	parentInfos := YByteRunReader on: rest readSection.
	typeRefs := YUintRunReader on: rest readSection.
	lengths := YUintRunReader on: rest readSection
]

{ #category : 'initialization' }
YUpdateDecoderV2 >> setRest: aReader [

	rest := aReader.
	deleteClock := 0
]
