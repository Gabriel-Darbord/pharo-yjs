"
I tell how much of a document somebody has: for each client the number of its elements that have arrived. Whoever gets me can send exactly the rest.

```smalltalk
| document |
document := YDocument new.
document clientId: 1.
(document getText: 't') add: 'abc'.
document stateVector clockOf: 1. ""3""
```
"
Class {
	#name : 'YStateVector',
	#superclass : 'Object',
	#instVars : [
		'clocks'
	],
	#category : 'Yjs-Core-Structs',
	#package : 'Yjs-Core',
	#tag : 'Structs'
}

{ #category : 'instance creation' }
YStateVector class >> fromBytes: aByteArray [
	"Answer the state vector that asBytes wrote."

	| reader vector |
	reader := YReader on: aByteArray.
	vector := self readFrom: reader.
	reader atEnd ifFalse: [ YDecodeError signal: 'There are bytes after the state vector' ].
	^ vector
]

{ #category : 'instance creation' }
YStateVector class >> readFrom: aReader [

	| vector |
	vector := self new.
	aReader readUint timesRepeat: [ vector clockOf: aReader readUint put: aReader readUint ].
	^ vector
]

{ #category : 'comparing' }
YStateVector >> = anObject [

	self == anObject ifTrue: [ ^ true ].
	(self class = anObject class and: [ self size = anObject size ]) ifFalse: [ ^ false ].
	self clientsAndClocksDo: [ :client :clock |
		((anObject includesClient: client) and: [ (anObject clockOf: client) = clock ]) ifFalse: [ ^ false ] ].
	^ true
]

{ #category : 'converting' }
YStateVector >> asBytes [
	"Both versions of the format write a state vector in the same way."

	^ YWriter streamContents: [ :writer | self writeOn: writer ]
]

{ #category : 'accessing' }
YStateVector >> clients [

	^ clocks keys
]

{ #category : 'enumerating' }
YStateVector >> clientsAndClocksDo: aBlock [
	"Every transaction does this a few times. OrderedDictionary>>keysAndValuesDo: would make objects for each client."

	clocks keysDo: [ :client | aBlock value: client value: (self clockOf: client) ]
]

{ #category : 'accessing' }
YStateVector >> clockOf: aClient [
	"Answer how many elements of aClient have arrived."

	^ clocks at: aClient ifAbsent: [ 0 ]
]

{ #category : 'accessing' }
YStateVector >> clockOf: aClient put: aClock [

	clocks at: aClient put: aClock
]

{ #category : 'comparing' }
YStateVector >> hash [

	^ clocks inject: clocks size hash into: [ :hash :clock | hash bitXor: clock hash ]
]

{ #category : 'testing' }
YStateVector >> includesClient: aClient [

	^ clocks includesKey: aClient
]

{ #category : 'initialization' }
YStateVector >> initialize [

	super initialize.
	clocks := OrderedDictionary new
]

{ #category : 'testing' }
YStateVector >> isEmpty [

	^ clocks isEmpty
]

{ #category : 'accessing' }
YStateVector >> noteMissing: aClient clock: aClock [
	"Keep the lowest clock that is waited for."

	((self includesClient: aClient) and: [ (self clockOf: aClient) <= aClock ]) ifFalse: [ self clockOf: aClient put: aClock ]
]

{ #category : 'copying' }
YStateVector >> postCopy [

	super postCopy.
	clocks := clocks copy
]

{ #category : 'printing' }
YStateVector >> printOn: aStream [

	super printOn: aStream.
	aStream nextPut: $(.
	clocks associations do: [ :each | aStream print: each ] separatedBy: [ aStream space ].
	aStream nextPut: $)
]

{ #category : 'accessing' }
YStateVector >> size [

	^ clocks size
]

{ #category : 'enumerating' }
YStateVector >> sortedClientsAndClocksDo: aBlock [
	"Evaluate aBlock from the highest client to the lowest, the order in which they are written."

	(clocks keys asArray sort: [ :a :b | a > b ]) do: [ :client | aBlock value: client value: (clocks at: client) ]
]

{ #category : 'writing' }
YStateVector >> writeOn: aWriter [

	aWriter writeUint: clocks size.
	self sortedClientsAndClocksDo: [ :client :clock |
			aWriter
				writeUint: client;
				writeUint: clock ]
]
