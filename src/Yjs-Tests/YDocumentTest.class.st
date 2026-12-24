"
I test documents: transactions, updates, client ids and documents inside of documents. I follow `doc.tests.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YDocumentTest',
	#superclass : 'YTestCase',
	#category : 'Yjs-Tests-Counterparts',
	#package : 'Yjs-Tests',
	#tag : 'Counterparts'
}

{ #category : 'tests - documents inside' }
YDocumentTest >> namesIn: aCollection [

	^ (aCollection collect: [ :each | each guid ] as: Array) sorted
]

{ #category : 'tests' }
YDocumentTest >> testClientIdUsedTwice [

	| first second |
	first := YDocument new
		         clientId: 0;
		         yourself.
	second := YDocument new
		          clientId: 0;
		          yourself.
	(first getArray: 'a') addAll: #( 1 2 ).
	second applyUpdate: first asUpdate.
	self deny: second clientId equals: first clientId
]

{ #category : 'tests' }
YDocumentTest >> testDestroy [

	| document told |
	document := YDocument new.
	told := false.
	document when: YDocumentDestroyed do: [ :event | told := true ].
	document destroy.
	self assert: told.
	self assert: document isDestroyed
]

{ #category : 'tests - documents inside' }
YDocumentTest >> testDocumentThatLoadsItself [

	| document copy events |
	document := YDocument new.
	(document getArray: '') add: (YDocument new
			 autoLoad: true;
			 yourself).
	copy := YDocument new.
	events := OrderedCollection new.
	copy when: YSubdocumentsChanged do: [ :event | events add: event ].
	copy applyUpdate: document asUpdate.
	self assert: (copy getArray: '') first shouldLoad.
	self assert: (copy getArray: '') first autoLoad.
	self assert: events last loaded size equals: 1.
	self assert: events last added size equals: 1
]

{ #category : 'tests - documents inside' }
YDocumentTest >> testDocumentsInside [

	| document map events first copy |
	document := YDocument new.
	document load.
	events := self watch: document.
	map := document getMap: 'mysubdocs'.
	first := YDocument guid: 'a' options: Dictionary new.
	first load.
	map at: 'a' put: first.
	self assert: events last equals: #( #( 'a' ) #(  ) #( 'a' ) ).
	events removeAll.
	(map at: 'a') load.
	self assertEmpty: events.
	(map at: 'a') destroy.
	self assert: events last equals: #( #( 'a' ) #( 'a' ) #(  ) ).
	(map at: 'a') load.
	self assert: events last equals: #( #(  ) #(  ) #( 'a' ) ).
	map at: 'b' put: ((YDocument guid: 'a' options: Dictionary new)
			 shouldLoad: false;
			 yourself).
	self assert: events last equals: #( #( 'a' ) #(  ) #(  ) ).
	(map at: 'b') load.
	self assert: events last equals: #( #(  ) #(  ) #( 'a' ) ).
	map at: 'c' put: ((YDocument guid: 'c' options: Dictionary new)
			 load;
			 yourself).
	self assert: events last equals: #( #( 'c' ) #(  ) #( 'c' ) ).
	self assert: (self namesIn: document subdocuments) equals: #( 'a' 'a' 'c' ).
	copy := YDocument new.
	self assertEmpty: copy subdocuments.
	events := self watch: copy.
	copy applyUpdate: document asUpdate.
	self assert: events last equals: #( #( 'a' 'a' 'c' ) #(  ) #(  ) ).
	map := copy getMap: 'mysubdocs'.
	(map at: 'a') load.
	self assert: events last equals: #( #(  ) #(  ) #( 'a' ) ).
	map removeKey: 'a'.
	self assert: events last equals: #( #(  ) #( 'a' ) #(  ) ).
	self assert: (self namesIn: copy subdocuments) equals: #( 'a' 'c' )
]

{ #category : 'tests' }
YDocumentTest >> testErrorInTransactionKeepsWhatWasDone [

	| document list |
	document := YDocument new.
	list := document getArray: 'list'.
	self
		should: [
				document transact: [
						list add: 1.
						self error: 'stop' ] ]
		raise: Error
		whoseDescriptionIncludes: 'stop'
		description: 'The error of the block'.
	list add: 2.
	self assert: list asArray equals: #( 1 2 )
]

{ #category : 'tests - documents inside' }
YDocumentTest >> testLoadedAndSynced [

	| document loads syncs |
	document := YDocument new.
	loads := 0.
	syncs := OrderedCollection new.
	document when: YDocumentLoaded do: [ :event | loads := loads + 1 ].
	document when: YDocumentSynced do: [ :event | syncs add: document isSynced ].
	self deny: document isLoaded.
	document beSynced: true.
	self assert: document isLoaded.
	self assert: document isSynced.
	document beSynced: false.
	self assert: document isLoaded.
	self deny: document isSynced.
	self assert: loads equals: 1.
	self assert: syncs asArray equals: #( true false )
]

{ #category : 'tests - documents inside' }
YDocumentTest >> testNameOfADocumentInside [
	"It is a string of its own, and stays as it is once the document stands in another one. The other copies would not hear of a change."

	| document name inside update |
	document := YDocument new.
	{
		12.
		nil.
		#( 'a' ) } do: [ :each | self should: [ YDocument guid: each options: Dictionary new ] raise: YValueError ].
	name := 'guid' copy.
	inside := YDocument guid: name options: Dictionary new.
	(document getMap: 'map') at: 'inside' put: inside.
	update := document asUpdate.
	name at: 1 put: $X.
	self should: [ inside guid: 'other' ] raise: YError.
	self assert: inside guid equals: 'guid'.
	self assert: document asUpdate equals: update
]

{ #category : 'tests' }
YDocumentTest >> testNamesAreCopied [
	"Who changes the string of a name later does not rename what has the name."

	| document name |
	document := YDocument new.
	#( getArray: rootNamed: ) with: #( 'list' 'other' ) do: [ :selector :each |
			| root |
			name := each copy.
			root := document perform: selector with: name.
			name at: 1 put: $X.
			self assert: root name equals: each.
			self assert: (document rootNamed: each) identicalTo: root ].
	self assert: document roots keys asArray equals: #( 'list' 'other' ).
	name := 'guid' copy.
	document guid: name.
	name at: 1 put: $X.
	self assert: document guid equals: 'guid'
]

{ #category : 'tests' }
YDocumentTest >> testNamesAreStrings [

	| document map text element |
	document := YDocument new.
	map := document getMap: 'map'.
	text := document getText: 'text'.
	element := (document getXmlFragment: 'xml') add: (YXmlElement named: 'p').
	{
		12.
		nil.
		$a.
		#( 'a' ) } do: [ :each |
			{
				[ document getText: each ].
				[ document rootNamed: each ].
				[ document guid: each ].
				[ map at: each put: 1 ].
				[ text attributeAt: each put: 1 ].
				[ element attributeAt: each put: 1 ].
				[ (YXmlElement named: 'q') attributeAt: each put: 1 ].
				[ YXmlElement named: each ].
				[ YXmlHook named: each ] } do: [ :block | self should: block raise: YValueError ] ].
	self assert: document roots size equals: 3.
	self assertEmpty: map.
	self assertEmpty: text.
	self assertEmpty: element attributes
]

{ #category : 'tests' }
YDocumentTest >> testNoUpdateWithoutChange [

	| document |
	document := YDocument new.
	(document getArray: 'list') add: 1.
	document whenUpdatedDo: [ :event | self fail: 'nothing changed' ].
	document transact: [ (document getArray: 'list') asArray ].
	document applyUpdate: document asUpdate.
	self assert: (document getArray: 'list') asArray equals: #( 1 )
]

{ #category : 'tests' }
YDocumentTest >> testOriginOfNestedTransactions [
	"An observer that begins a transaction gets one of its own. A text at a snapshot needs one too, which Yjs calls cleanup."

	| document text origins |
	document := YDocument new.
	text := document getText: ''.
	origins := OrderedCollection new.
	document when: YTransactionCleaned do: [ :event |
			origins add: event origin.
			origins size <= 1 ifTrue: [
					text asDeltaIn: (YSnapshot of: document).
					document transact: [ text insert: 'a' at: 1 ] origin: 'nested' ] ].
	document transact: [ text insert: '0' at: 1 ] origin: 'first'.
	self assert: origins first equals: 'first'.
	self assert: origins last equals: 'nested'.
	self assert: origins size equals: 3
]

{ #category : 'tests' }
YDocumentTest >> testPlainValue [

	| document map |
	document := YDocument new.
	self assert: document asPlainValue isJson: '{}'.
	(document getArray: 'array') add: 'test1'.
	map := document getMap: 'map'.
	map at: 'k1' put: 'v1'.
	(map at: 'k2' put: YMap new) at: 'm2k1' put: 'm2v1'.
	self assert: document asPlainValue isJson: '{"array":["test1"],"map":{"k1":"v1","k2":{"m2k1":"m2v1"}}}'
]

{ #category : 'tests' }
YDocumentTest >> testRecursionAfterTransaction [
	"Many items at once, and an observer that reads them all."

	| document fragment seen |
	document := YDocument new.
	fragment := document getXmlFragment: ''.
	document when: YTransactionCleaned do: [ :event | event origin = 'test' ifTrue: [ seen := fragment asPlainValue ] ].
	document transact: [ 15000 timesRepeat: [ fragment add: (YXmlText with: $a) ] ] origin: 'test'.
	self assert: seen size equals: 15000
]

{ #category : 'tests - documents inside' }
YDocumentTest >> testReplacedDocumentInside [
	"A destroyed document leaves its place to a new one that is not loaded."

	| document list first second events copy |
	document := YDocument new.
	list := document getArray: ''.
	first := YDocument new.
	events := OrderedCollection new.
	document when: YSubdocumentsChanged do: [ :event | events add: event ].
	list add: first.
	self assert: first shouldLoad.
	self deny: first autoLoad.
	self assert: (events last added includes: first).
	self assert: (events last loaded includes: first).
	first destroy.
	second := list first.
	self deny: first identicalTo: second.
	self assert: (events last added includes: second).
	self deny: (events last loaded includes: second).
	second load.
	self assert: (events last loaded includes: second).
	copy := YDocument fromUpdate: document asUpdate.
	second := (copy getArray: '') first.
	self deny: second shouldLoad.
	copy when: YSubdocumentsChanged do: [ :event | events add: event ].
	second load.
	self assert: second shouldLoad.
	self assert: (events last loaded includes: second)
]

{ #category : 'tests' }
YDocumentTest >> testRootOfAnotherType [

	| document |
	document := YDocument new.
	document getMap: 'root'.
	self should: [ document getArray: 'root' ] raise: YError
]

{ #category : 'tests' }
YDocumentTest >> testRootWithEmptyName [

	| first second |
	first := YDocument new.
	(first getText: '') add: 'hi'.
	second := YDocument fromUpdate: first asUpdate.
	self assert: (second getText: '') string equals: 'hi'
]

{ #category : 'tests' }
YDocumentTest >> testUpdateTellsOnlyWhatIsNew [

	| document sizes |
	document := YDocument new.
	(document getText: 'text') add: (String new: 1000 withAll: $x).
	sizes := OrderedCollection new.
	document whenUpdatedDo: [ :event | sizes add: event update size ].
	document whenUpdatedV2Do: [ :event | sizes add: event update size ].
	(document getText: 'text') add: 'y'.
	self assert: sizes size equals: 2.
	sizes do: [ :each | self assert: each < 50 ]
]

{ #category : 'tests' }
YDocumentTest >> testUpdatesInAnyOrder [

	| source updates text |
	source := YDocument new.
	updates := OrderedCollection new.
	source whenUpdatedDo: [ :event | updates add: event update ].
	text := source getText: 'text'.
	'Hello' withIndexDo: [ :each :index | text insert: each at: index ].
	text removeAt: 1.
	updates permutationsDo: [ :each |
			| copy |
			copy := YDocument new.
			each do: [ :bytes | copy applyUpdate: bytes ].
			self assert: (copy getText: 'text') string equals: 'ello'.
			self deny: copy isWaiting.
			self assert: copy asUpdate equals: source asUpdate ]
]

{ #category : 'tests' }
YDocumentTest >> testWaitingForAMissingUpdate [

	| source updates copy |
	source := YDocument new.
	updates := OrderedCollection new.
	source whenUpdatedDo: [ :event | updates add: event update ].
	(source getText: 'text')
		add: 'a';
		add: 'b';
		add: 'c'.
	copy := YDocument new.
	copy applyUpdate: updates third.
	self assert: copy isWaiting.
	self assert: (copy getText: 'text') string equals: ''.
	copy
		applyUpdate: updates first;
		applyUpdate: updates third.
	self assert: (copy getText: 'text') string equals: 'a'.
	copy applyUpdate: updates second.
	self deny: copy isWaiting.
	self assert: (copy getText: 'text') string equals: 'abc'
]

{ #category : 'tests' }
YDocumentTest >> testWaitingUpdateIsPassedOn [
	"A copy that waits gives what it waits with to others."

	| source updates copy other |
	source := YDocument new.
	updates := OrderedCollection new.
	source whenUpdatedDo: [ :event | updates add: event update ].
	(source getText: 'text')
		add: 'a';
		add: 'b'.
	copy := YDocument fromUpdate: updates second.
	other := YDocument fromUpdate: updates first.
	other applyUpdate: copy asUpdate.
	self assert: (other getText: 'text') string equals: 'ab'
]

{ #category : 'tests - documents inside' }
YDocumentTest >> watch: aDocument [
	"Answer a collection that gets what each event tells."

	| events |
	events := OrderedCollection new.
	aDocument when: YSubdocumentsChanged do: [ :event |
			events add: {
					(self namesIn: event added).
					(self namesIn: event removed).
					(self namesIn: event loaded) } ].
	^ events
]
