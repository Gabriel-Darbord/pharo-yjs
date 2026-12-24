"
I undo and redo the changes that somebody made in some shared types, and leave alone what others did in the meantime.

```smalltalk
| document text manager |
document := YDocument new.
text := document getText: 'text'.
manager := YUndoManager on: text.
text insert: 'mine' at: 1.
document transact: [ text insert: 'theirs ' at: 1 ] origin: 'somebody else'.
manager undo.
text string. ""'theirs '""
```

I follow the transactions whose origin is one of `trackedOrigins`, or an instance of a class that is one. At first these are nil, which is a transaction that names no origin, and I myself. Two strings or two numbers that are equal are the same origin. Of anything else only the object itself is, so that two users who look the same stay two.

Changes that follow each other within `captureTimeout` milliseconds are one step. Send stopCapturing to begin a new one. What a step needs is kept in the document until the step is forgotten.

An undo that brings back a type which stood in another one can leave the copies with another order in it, as in Yjs. `docs/convergence.md` tells when.

Announcements: YUndoStepAdded, YUndoStepUpdated, YUndoStepDone and YUndoStepsCleared, by when:do:.

Reference: `UndoManager.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YUndoManager',
	#superclass : 'Object',
	#instVars : [
		'document',
		'scope',
		'undoSteps',
		'redoSteps',
		'trackedOrigins',
		'captureTimeout',
		'clock',
		'captureFilter',
		'deleteFilter',
		'ignoresRemoteKeyChanges',
		'lastChange',
		'currentStep',
		'mode',
		'announcer'
	],
	#category : 'Yjs-Core-Undo',
	#package : 'Yjs-Core',
	#tag : 'Undo'
}

{ #category : 'instance creation' }
YUndoManager class >> on: aTypeOrDocument [
	"Follow one shared type with all that is in it, or a whole document."

	^ self onAll: { aTypeOrDocument }
]

{ #category : 'instance creation' }
YUndoManager class >> onAll: aCollection [
	"Follow some shared types of one document."

	^ self new
		  setDocument: aCollection anyOne document;
		  addAllToScope: aCollection;
		  yourself
]

{ #category : 'accessing' }
YUndoManager >> addAllToScope: aCollection [

	aCollection do: [ :each |
			each document == document ifFalse: [ YError signal: 'All types of an undo manager must be in one document' ].
			(scope includes: each) ifFalse: [ scope add: each ] ]
]

{ #category : 'accessing' }
YUndoManager >> addToScope: aType [
	"Follow another type of my document too."

	self addAllToScope: { aType }
]

{ #category : 'testing' }
YUndoManager >> canRedo [

	^ redoSteps isNotEmpty
]

{ #category : 'testing' }
YUndoManager >> canUndo [

	^ undoSteps isNotEmpty
]

{ #category : 'private' }
YUndoManager >> capture: aTransaction [
	"Make a step of aTransaction, or a part of the last one."

	| insertions steps mayJoin now |
	(self follows: aTransaction) ifFalse: [ ^ self ].
	steps := mode = #undo
		         ifTrue: [ redoSteps ]
		         ifFalse: [ undoSteps ].
	mode = #undo ifTrue: [ self stopCapturing ].
	mode ifNil: [ self clearRedoSteps ].
	insertions := aTransaction insertions.
	now := clock value.
	mayJoin := mode isNil and: [ lastChange isNotNil and: [ now - lastChange < captureTimeout and: [ steps isNotEmpty ] ] ].
	mayJoin
		ifTrue: [ steps last addInsertions: insertions deletions: aTransaction deleteSet ]
		ifFalse: [ steps add: (YUndoStep insertions: insertions deletions: aTransaction deleteSet) ].
	mode ifNil: [ lastChange := now ].
	aTransaction
		structsIn: aTransaction deleteSet
		do: [ :each | (each isItem and: [ self isInScope: each ]) ifTrue: [ each keep: true ] ].
	self
		tell: (mayJoin
				 ifTrue: [ YUndoStepUpdated ]
				 ifFalse: [ YUndoStepAdded ])
		step: steps last
		action: (mode = #undo
				 ifTrue: [ #redo ]
				 ifFalse: [ #undo ])
		transaction: aTransaction
]

{ #category : 'accessing' }
YUndoManager >> captureFilter: aBlock [
	"Take only the transactions for which aBlock answers true."

	captureFilter := aBlock
]

{ #category : 'accessing' }
YUndoManager >> captureTimeout [

	^ captureTimeout
]

{ #category : 'accessing' }
YUndoManager >> captureTimeout: milliseconds [
	"Changes with less time between them become one step. With 0 each transaction is a step."

	captureTimeout := milliseconds
]

{ #category : 'undoing' }
YUndoManager >> clear [
	"Forget all steps."

	self clearUndo: true redo: true
]

{ #category : 'undoing' }
YUndoManager >> clearRedoSteps [

	self clearUndo: false redo: true
]

{ #category : 'private' }
YUndoManager >> clearUndo: isUndo redo: isRedo [

	((isUndo and: [ self canUndo ]) or: [ isRedo and: [ self canRedo ] ]) ifFalse: [ ^ self ].
	document transact: [ :transaction |
			isUndo ifTrue: [
					self forget: undoSteps in: transaction.
					undoSteps := OrderedCollection new ].
			isRedo ifTrue: [
					self forget: redoSteps in: transaction.
					redoSteps := OrderedCollection new ].
			announcer ifNotNil: [ announcer announce: (YUndoStepsCleared manager: self) ] ]
]

{ #category : 'undoing' }
YUndoManager >> clearUndoSteps [

	self clearUndo: true redo: false
]

{ #category : 'accessing' }
YUndoManager >> clock: aBlock [
	"aBlock answers the present time in milliseconds. Tests give their own."

	clock := aBlock
]

{ #category : 'accessing' }
YUndoManager >> currentStep [
	"Answer the step that I undo or redo now, or nil. An observer finds in its `meta` what was stored there."

	^ currentStep
]

{ #category : 'accessing' }
YUndoManager >> deleteFilter: aBlock [
	"An undo deletes an item that was inserted only when aBlock answers true for it."

	deleteFilter := aBlock
]

{ #category : 'private' }
YUndoManager >> do: aSymbol with: aCollection [
	"Take steps from aCollection until one of them changes something."

	| done last |
	mode := aSymbol.
	[
		done := document
			        transact: [ :transaction |
					        | step |
					        last := transaction.
					        [ aCollection isEmpty or: [ step isNotNil ] ] whileFalse: [
							        currentStep := aCollection removeLast.
							        (self revert: currentStep in: transaction) ifTrue: [ step := currentStep ] ].
					        transaction changes keysAndValuesDo: [ :type :change | change isListChanged ifTrue: [ type clearMarkers ] ].
					        step ]
			        origin: self ] ensure: [
			mode := nil.
			currentStep := nil ].
	done ifNotNil: [
			self
				tell: YUndoStepDone
				step: done
				action: aSymbol
				transaction: last ].
	^ done
]

{ #category : 'accessing' }
YUndoManager >> document [

	^ document
]

{ #category : 'private' }
YUndoManager >> follows: aTransaction [

	(captureFilter value: aTransaction) ifFalse: [ ^ false ].
	(scope anySatisfy: [ :each | each == document or: [ aTransaction parentChanges includesKey: each ] ]) ifFalse: [ ^ false ].
	^ (trackedOrigins includes: aTransaction origin) or: [
		  aTransaction origin isNotNil and: [ trackedOrigins includes: aTransaction origin class ] ]
]

{ #category : 'private' }
YUndoManager >> forget: aCollection in: aTransaction [
	"Nobody needs what these steps deleted any more."

	aCollection do: [ :step |
		aTransaction structsIn: step deletions do: [ :each | (each isItem and: [ self isInScope: each ]) ifTrue: [ each keep: false ] ] ]
]

{ #category : 'testing' }
YUndoManager >> hasStepDeleting: anId [
	"Answer whether one of my steps deleted the element."

	^ {
		  undoSteps.
		  redoSteps } anySatisfy: [ :steps | steps anySatisfy: [ :each | each deletions includesClient: anId client clock: anId clock ] ]
]

{ #category : 'accessing' }
YUndoManager >> ignoresRemoteKeyChanges [

	^ ignoresRemoteKeyChanges
]

{ #category : 'accessing' }
YUndoManager >> ignoresRemoteKeyChanges: aBoolean [
	"A key that somebody else changed since is left alone by an undo, unless aBoolean is true."

	ignoresRemoteKeyChanges := aBoolean
]

{ #category : 'initialization' }
YUndoManager >> initialize [

	super initialize.
	scope := OrderedCollection new.
	undoSteps := OrderedCollection new.
	redoSteps := OrderedCollection new.
	trackedOrigins := self newOrigins.
	trackedOrigins
		add: nil;
		add: self.
	captureTimeout := 500.
	clock := [ Time millisecondClockValue ].
	captureFilter := [ :transaction | true ].
	deleteFilter := [ :item | true ].
	ignoresRemoteKeyChanges := false
]

{ #category : 'testing' }
YUndoManager >> isInScope: anItem [

	^ scope anySatisfy: [ :each | each == document or: [ anItem parent isInside: each ] ]
]

{ #category : 'testing' }
YUndoManager >> isRedoing [

	^ mode = #redo
]

{ #category : 'testing' }
YUndoManager >> isUndoing [
	"Tell an observer whether the change it hears of is an undo of mine."

	^ mode = #undo
]

{ #category : 'private' }
YUndoManager >> itemsInsertedBy: aStep in: aTransaction [
	"Answer the items that are there now for what aStep inserted. An item may have been undone and redone since."

	| items store |
	items := OrderedCollection new.
	store := aTransaction store.
	aTransaction structsIn: aStep insertions do: [ :struct |
			| item |
			item := struct.
			(item isItem and: [ item redone isNotNil ]) ifTrue: [
					item := store structAt: item id followingRedone: true do: [ :found :offset |
							        offset > 0
								        ifTrue: [ store structStartingAt: (found id plus: offset) in: aTransaction ]
								        ifFalse: [ found ] ] ].
			(item isItem and: [ item isDeleted not and: [ self isInScope: item ] ]) ifTrue: [ items add: item ] ].
	^ items
]

{ #category : 'private' }
YUndoManager >> newOrigins [
	"Answer a set that compares as the one of JavaScript: strings and numbers by value, and all other objects by identity. Two users who are told by equal dictionaries are two origins."

	^ PluggableSet new
		  equalBlock: [ :a :b | a == b or: [ (a isString or: [ a isNumber ]) and: [ a = b ] ] ];
		  hashBlock: [ :each |
				  (each isString or: [ each isNumber ])
					  ifTrue: [ each hash ]
					  ifFalse: [ each identityHash ] ];
		  yourself
]

{ #category : 'undoing' }
YUndoManager >> redo [
	"Do again what was undone last. Answer the step, or nil."

	^ self do: #redo with: redoSteps
]

{ #category : 'accessing' }
YUndoManager >> redoSteps [

	^ redoSteps
]

{ #category : 'dependencies' }
YUndoManager >> release [
	"Stop following the document."

	trackedOrigins remove: self ifAbsent: [ ].
	document stopTelling: self.
	announcer := nil
]

{ #category : 'private' }
YUndoManager >> revert: aStep in: aTransaction [
	"Delete what aStep inserted and bring back what it deleted. Answer whether something changed."

	| toDelete toRedo hasChanged redo |
	toDelete := self itemsInsertedBy: aStep in: aTransaction.
	toRedo := OrderedIdentityDictionary new.
	aTransaction structsIn: aStep deletions do: [ :each |
			(each isItem and: [ (self isInScope: each) and: [ (aStep insertions includesStruct: each) not ] ]) ifTrue: [
				toRedo at: each put: each ] ].
	redo := YRedo
		        in: aTransaction
		        for: self
		        step: aStep
		        items: toRedo.
	hasChanged := false.
	toRedo keysDo: [ :each | (redo redo: each) ifNotNil: [ hasChanged := true ] ].
	toDelete reverseDo: [ :each |
			(deleteFilter value: each) ifTrue: [
					each deleteIn: aTransaction.
					hasChanged := true ] ].
	^ hasChanged
]

{ #category : 'initialization' }
YUndoManager >> setDocument: aDocument [

	document := aDocument.
	document when: YTransactionEnded do: [ :event | self capture: event transaction ] for: self.
	document when: YDocumentDestroyed do: [ self release ] for: self
]

{ #category : 'undoing' }
YUndoManager >> stopCapturing [
	"The next change begins a new step."

	lastChange := nil
]

{ #category : 'private' }
YUndoManager >> tell: anEventClass step: aStep action: aSymbol transaction: aTransaction [

	announcer ifNil: [ ^ self ].
	announcer announce: ((anEventClass manager: self)
			 setStep: aStep
			 action: aSymbol
			 origin: aTransaction origin
			 changedTypes: aTransaction parentChanges keys)
]

{ #category : 'accessing' }
YUndoManager >> trackedOrigins [
	"Answer the origins that I follow. Add yours, or a class for all its instances. A string or a number stands for every one that is equal, another object only for itself."

	^ trackedOrigins
]

{ #category : 'undoing' }
YUndoManager >> undo [
	"Take back the last step. Answer it, or nil when there is none that changes something."

	^ self do: #undo with: undoSteps
]

{ #category : 'accessing' }
YUndoManager >> undoSteps [

	^ undoSteps
]

{ #category : 'observing' }
YUndoManager >> when: anEventClass do: aBlock [
	"Evaluate aBlock with each YUndoEvent of a class. Answer the subscription, which stops with `unregister`."

	announcer ifNil: [ announcer := Announcer new ].
	^ announcer when: anEventClass do: aBlock for: aBlock receiver
]
