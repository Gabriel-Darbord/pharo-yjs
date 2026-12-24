"
I am the document of one of the writers of a concurrent `YTrace`. I get what the others wrote only when the recording says that this writer had it already.

The updates of all the writers are in one array, at the index of their transaction. The recording counts the transactions from 0.

"
Class {
	#name : 'YTraceCopy',
	#superclass : 'Object',
	#instVars : [
		'document',
		'text',
		'transactions',
		'updates',
		'seen'
	],
	#category : 'Yjs-Judge',
	#package : 'Yjs-Judge'
}

{ #category : 'instance creation' }
YTraceCopy class >> client: anInteger transactions: anArray updates: anotherArray [

	^ self new setClient: anInteger transactions: anArray updates: anotherArray
]

{ #category : 'running' }
YTraceCopy >> bring: aCollection [
	"Get the transactions with these indexes, and all those that came before them."

	| missing waiting |
	missing := OrderedCollection new.
	waiting := aCollection asOrderedCollection.
	[ waiting isEmpty ] whileFalse: [
			| index |
			index := waiting removeLast.
			(seen includes: index) ifFalse: [
					seen add: index.
					missing add: index.
					waiting addAll: (self parentsOf: index) ] ].
	missing sort do: [ :index | document applyUpdate: (updates at: index) ]
]

{ #category : 'accessing' }
YTraceCopy >> document [

	^ document
]

{ #category : 'running' }
YTraceCopy >> parentsOf: anInteger [

	^ ((transactions at: anInteger) at: 'parents') collect: [ :each | each + 1 ]
]

{ #category : 'initialization' }
YTraceCopy >> setClient: anInteger transactions: anArray updates: anotherArray [

	document := YDocument new clientId: anInteger.
	text := document getText: 'text'.
	transactions := anArray.
	updates := anotherArray.
	seen := Set new
]

{ #category : 'running' }
YTraceCopy >> write: anInteger [
	"Do the transaction with this index, and keep its update for the others."

	| subscription |
	self bring: (self parentsOf: anInteger).
	updates at: anInteger put: #[ 0 0 ].
	subscription := document whenUpdatedDo: [ :event | updates at: anInteger put: event update ].
	text applyPatches: ((transactions at: anInteger) at: 'patches').
	document announcer removeSubscription: subscription.
	seen add: anInteger
]
