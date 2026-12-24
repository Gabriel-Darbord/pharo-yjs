"
I am a run of elements that one client inserted one after the other. The elements of a client are numbered from 0, and that number is their clock: `clock` is the one of my first element, and `length` tells how many follow.

My subclasses are YItem, for elements with a place in the document, YGarbage, for elements whose place is forgotten, and YSkip, for a gap in an update.
"
Class {
	#name : 'YStruct',
	#superclass : 'Object',
	#instVars : [
		'client',
		'clock',
		'length'
	],
	#category : 'Yjs-Core-Structs',
	#package : 'Yjs-Core',
	#tag : 'Structs'
}

{ #category : 'instance creation' }
YStruct class >> client: aClient clock: aClock length: aLength [

	^ self new setClient: aClient clock: aClock length: aLength
]

{ #category : 'joining' }
YStruct >> absorb: aStruct [
	"Take over aStruct if it belongs to me. Answer whether I did."

	(self canTakeOver: aStruct) ifFalse: [ ^ false ].
	self takeOver: aStruct.
	^ true
]

{ #category : 'joining' }
YStruct >> canTakeOver: aStruct [
	"Answer whether aStruct, which follows me, is of my kind, so that one struct can stand for both."

	^ self class == aStruct class
]

{ #category : 'accessing' }
YStruct >> client [

	^ client
]

{ #category : 'accessing' }
YStruct >> clock [

	^ clock
]

{ #category : 'accessing' }
YStruct >> endClock [
	"Answer the clock of the element that would follow me."

	^ clock + length
]

{ #category : 'accessing' }
YStruct >> id [
	"Answer the name of my first element."

	^ YId client: client clock: clock
]

{ #category : 'integration' }
YStruct >> integrateIn: aTransaction from: offset [
	"Become part of the document. My first offset elements already are."

	self subclassResponsibility
]

{ #category : 'testing' }
YStruct >> isDeleted [

	^ true
]

{ #category : 'testing' }
YStruct >> isItem [

	^ false
]

{ #category : 'testing' }
YStruct >> isSkip [

	^ false
]

{ #category : 'accessing' }
YStruct >> lastId [
	"Answer the name of my last element."

	^ YId client: client clock: clock + length - 1
]

{ #category : 'accessing' }
YStruct >> length [

	^ length
]

{ #category : 'accessing' }
YStruct >> length: anInteger [

	length := anInteger
]

{ #category : 'integration' }
YStruct >> missingClientIn: aStore [
	"Answer a client of whom an element must arrive before me, or nil."

	^ nil
]

{ #category : 'obfuscating' }
YStruct >> obfuscateWith: anObfuscator [

	
]

{ #category : 'printing' }
YStruct >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		print: client;
		nextPut: $:;
		print: clock;
		nextPut: $+;
		print: length;
		nextPut: $)
]

{ #category : 'integration' }
YStruct >> resolveIn: aTransaction [
	"All that I need is there: replace the names by the objects."

	
]

{ #category : 'integration' }
YStruct >> resolveRootIn: aDocument [
	"Only an item can belong to a root type."

	
]

{ #category : 'initialization' }
YStruct >> setClient: aClient clock: aClock length: aLength [

	client := aClient.
	clock := aClock.
	length := aLength
]

{ #category : 'joining' }
YStruct >> takeOver: aStruct [
	"Stand for aStruct too. Ask canTakeOver: first."

	length := length + aStruct length
]

{ #category : 'accessing' }
YStruct >> type [
	"Answer the shared type that I hold, or nil."

	^ nil
]

{ #category : 'splitting' }
YStruct >> withoutFirst: anInteger [
	"Answer a struct for my elements but the first anInteger ones."

	^ self class client: client clock: clock + anInteger length: length - anInteger
]

{ #category : 'writing' }
YStruct >> writeOn: anEncoder from: offset [
	"Write my elements but the first offset ones."

	self subclassResponsibility
]
