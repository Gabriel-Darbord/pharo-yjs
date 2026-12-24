"
I follow `updates.tests.js` and `encoding.tests.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YUpdateTest',
	#superclass : 'YTestCase',
	#category : 'Yjs-Tests-Counterparts',
	#package : 'Yjs-Tests',
	#tag : 'Counterparts'
}

{ #category : 'asserting' }
YUpdateTest >> assert: updates mergedBy: mergeBlock giveListOf: aDocument [
	"The updates are in version 2. Merge them in several orders and groups, and apply the results. mergeBlock merges a collection of them."

	| cases first |
	first := mergeBlock value: updates.
	cases := {
		         first.
		         (mergeBlock value: {
				          (mergeBlock value: (updates allButFirst: 2)).
				          (mergeBlock value: (updates first: 2)) }).
		         (mergeBlock value: {
				          (mergeBlock value: (updates allButFirst: 2)).
				          (mergeBlock value: (updates copyFrom: 2 to: 3)).
				          updates first }).
		         (mergeBlock value: {
				          (mergeBlock value: {
						           updates first.
						           updates third }).
				          (mergeBlock value: {
						           updates second.
						           updates fourth }).
				          (mergeBlock value: (updates allButFirst: 4) , { (YUpdate version2Of: #[ 0 0 ]) }) }) }.
	cases := cases copyWith: (mergeBlock value: cases).
	cases do: [ :merged |
			| copy update |
			copy := YDocument new
				        isCollecting: false;
				        yourself.
			copy applyUpdateV2: merged.
			self assert: (copy getArray: '') asArray equals: (aDocument getArray: '') asArray.
			self assert: copy stateVectorBytes equals: (YUpdate stateVectorOfV2: merged).
			update := YUpdate fromBytesV2: merged.
			update firstClocks clientsAndClocksDo: [ :client :clock | self assert: clock equals: 0 ].
			self assert: update endClocks equals: copy stateVector.
			self assertDifferencesOf: merged after: updates ]
]

{ #category : 'asserting' }
YUpdateTest >> assertDifferencesOf: merged after: updates [
	"What an update has beyond the first updates is what the other ones have."

	1 to: updates size - 1 do: [ :index |
			| rest difference |
			rest := YUpdate fromBytesV2: (YUpdate mergeV2: (updates allButFirst: index)).
			difference := YUpdate fromBytesV2:
				              (YUpdate differenceV2: merged since: (YUpdate stateVectorOfV2: (YUpdate mergeV2: (updates first: index)))).
			self assert: difference firstClocks equals: rest firstClocks.
			self assert: difference endClocks equals: rest endClocks ]
]

{ #category : 'asserting' }
YUpdateTest >> mergers [
	"Three ways to merge updates of version 2: directly, through version 1, and with a document."

	^ {
		  [ :updates | YUpdate mergeV2: updates ].
		  [ :updates | YUpdate version2Of: (YUpdate merge: (updates collect: [ :each | YUpdate version1Of: each ])) ].
		  [ :updates |
			  | document |
			  document := YDocument new
				              isCollecting: false;
				              yourself.
			  updates do: [ :each | document applyUpdateV2: each ].
			  document asUpdateV2 ] }
]

{ #category : 'tests' }
YUpdateTest >> testDifferenceFromADocument [

	| document bytes vector |
	document := YDocument new.
	(document getText: 'text') add: 'Hello'.
	vector := document stateVectorBytes.
	(document getText: 'text')
		add: ' world';
		removeAt: 1.
	bytes := document asUpdate.
	self assert: (YUpdate difference: bytes since: vector) equals: (document asUpdateSince: vector).
	self assert: (YUpdate differenceV2: document asUpdateV2 since: vector) equals: (document asUpdateV2Since: vector)
]

{ #category : 'tests' }
YUpdateTest >> testKeysInVersion2 [
	"The name of an attribute is written once."

	| texts |
	texts := (self groupOf: 2) texts.
	texts first insert: 'a' at: 1 attributes: { ('italic' -> true) } asDictionary.
	texts first insert: 'b' at: 1.
	texts first insert: 'c' at: 1 attributes: { ('italic' -> true) } asDictionary.
	(group document: 2) applyUpdateV2: (group document: 1) asUpdateV2.
	self
		assert: texts second asDelta
		isDelta: '[{"insert":"c","attributes":{"italic":true}},{"insert":"b"},{"insert":"a","attributes":{"italic":true}}]'.
	self assertAllSame
]

{ #category : 'tests' }
YUpdateTest >> testKindsOfContent [

	| kinds |
	kinds := YContent allSubclasses reject: [ :each | each isAbstract ] thenCollect: [ :each | each basicNew ref ].
	self assertCollection: kinds asSet hasSameElements: (1 to: 9).
	self should: [ YContent readFrom: nil ref: 11 ] raise: YDecodeError
]

{ #category : 'tests' }
YUpdateTest >> testMergeOfDeletions [

	self mergers do: [ :merger |
			| document updates |
			document := YDocument new
				            isCollecting: false;
				            yourself.
			updates := self updatesOf: document during: [ :list |
					           list
						           addAll: #( 1 2 );
						           removeAt: 2;
						           insertAll: #( 3 4 ) at: 1;
						           removeFrom: 2 to: 3 ].
			self assert: updates mergedBy: merger giveListOf: document ]
]

{ #category : 'tests' }
YUpdateTest >> testMergeOfDocuments [

	| lists |
	lists := (self groupOf: 3) arrays.
	lists first add: 1.
	lists second add: 2.
	self assertAllSame.
	self mergers do: [ :merger |
			| merged |
			merged := YDocument fromUpdateV2: (merger value: (group documents collect: [ :each | each asUpdateV2 ])).
			self assert: (merged getArray: 'array') asArray equals: lists first asArray ]
]

{ #category : 'tests' }
YUpdateTest >> testMergeOfInsertions [

	self mergers do: [ :merger |
			| document updates |
			document := YDocument new
				            isCollecting: false;
				            yourself.
			updates := self updatesOf: document during: [ :list | 1 to: 4 do: [ :each | list addFirst: each ] ].
			self assert: updates mergedBy: merger giveListOf: document ]
]

{ #category : 'tests' }
YUpdateTest >> testMergeOfNothing [

	self assert: (YUpdate merge: #(  )) equals: #[ 0 0 ].
	self assert: (YUpdate mergeV2: #(  )) equals: YDocument new asUpdateV2
]

{ #category : 'tests' }
YUpdateTest >> testMergeOfWaitingUpdates [
	"Each document knows one more update than the one before, and they come in the wrong order."

	| source updates bytes |
	source := YDocument new.
	updates := OrderedCollection new.
	source whenUpdatedDo: [ :event | updates add: event update ].
	'nenor' reversed do: [ :each | (source getText: 'text') insert: each at: 1 ].
	bytes := YDocument new asUpdate.
	#( 1 2 4 3 5 ) do: [ :index |
			| document |
			document := YDocument fromUpdate: bytes.
			document applyUpdate: (updates at: index).
			bytes := document asUpdate ].
	self assert: ((YDocument fromUpdate: bytes) getText: 'text') string equals: 'nenor'
]

{ #category : 'tests' }
YUpdateTest >> testObfuscate [

	| document hidden element secret delta list |
	document := YDocument new.
	(document getText: 'text') applyDelta: (YDelta new
			 insert: 'text' attributes: { ('bold' -> true) } asDictionary;
			 insert: { ('href' -> 'supersecreturl') } asDictionary;
			 yourself).
	(document getMap: 'map')
		at: 'key' put: 'secret1';
		at: 'key' put: 'secret2'.
	element := YXmlElement named: 'secretnodename'.
	element attributeAt: 'attr' put: 'val'.
	secret := YDocument guid: 'secret' options: Dictionary new.
	(document getArray: 'array') addAll: {
			'teststring'.
			42.
			element.
			secret }.
	hidden := YDocument fromUpdate: (YUpdateObfuscator new obfuscate: document asUpdate).
	delta := (hidden getText: 'text') asDelta asJsonValue.
	self assert: delta size equals: 2.
	self assert: (delta first at: 'insert') size equals: 4.
	self deny: (delta first at: 'insert') equals: 'text'.
	self assert: (delta first at: 'attributes') size equals: 1.
	self deny: ((delta first at: 'attributes') includesKey: 'bold').
	self assert: delta second keys asArray equals: #( 'insert' ).
	self assert: (hidden getMap: 'map') size equals: 1.
	self deny: ((hidden getMap: 'map') includesKey: 'key').
	list := (hidden getArray: 'array') asArray.
	self assert: list size equals: 4.
	self deny: list first equals: 'teststring'.
	self deny: list second equals: 42.
	self deny: list third nodeName equals: 'secretnodename'.
	self assert: list third attributes size equals: 1.
	self deny: (list third hasAttribute: 'attr').
	self deny: list fourth guid equals: 'secret'
]

{ #category : 'tests' }
YUpdateTest >> testStateVectorOfADifference [
	"An update that continues what somebody else must have already says nothing about the beginning."

	| document vector |
	document := YDocument new.
	(document getText: '') add: 'a'.
	document whenUpdatedDo: [ :event | vector := YUpdate stateVectorOf: event update ].
	(document getText: '') insert: 'a' at: 1.
	self assert: vector equals: #[ 0 ]
]

{ #category : 'tests' }
YUpdateTest >> testStateVectorStopsAtAGap [

	| document updates vector |
	document := YDocument new.
	updates := OrderedCollection new.
	document whenUpdatedDo: [ :event | updates add: event update ].
	#( 'a' 'b' 'c' ) do: [ :each | (document getText: '') insert: each at: 1 ].
	vector := YUpdate stateVectorOf: (YUpdate merge: {
				           updates first.
				           updates third }).
	self assert: vector equals: (YDocument fromUpdate: updates first) stateVectorBytes
]

{ #category : 'tests' }
YUpdateTest >> testWhoNeedsTheUpdate [
	"The origin of a change knows it, but not what had waited in the document and came in with it. That holds for a deletion too."

	| source updates new |
	source := YDocument new.
	updates := OrderedCollection new.
	source whenUpdatedDo: [ :event | updates add: event update ].
	(source getText: 'text')
		add: 'a';
		add: 'b';
		removeAt: 1.
	{
		{
			1.
			#( false ) }.
		{
			2.
			#( true ) }.
		{
			3.
			#( true ) } } do: [ :each |
			| document |
			document := YDocument new.
			each first = 1 ifFalse: [ document applyUpdate: (updates at: each first) ].
			new := OrderedCollection new.
			document whenUpdatedDo: [ :event |
					self assert: (event isNewFor: #somebody).
					new add: (event isNewFor: #sender) ].
			document applyUpdate: updates first origin: #sender.
			self assert: new asArray equals: each second ]
]

{ #category : 'asserting' }
YUpdateTest >> updatesOf: aDocument during: aBlock [

	| updates |
	updates := OrderedCollection new.
	aDocument whenUpdatedV2Do: [ :event | updates add: event update ].
	aBlock value: (aDocument getArray: '').
	^ updates asArray
]
