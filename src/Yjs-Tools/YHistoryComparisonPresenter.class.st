"
I compare a text of a document at two moments of its YHistory. One chooses the text and the two revisions, and I show the YTextComparison.

The labels come from the shared map `users`, where a YPermanentUserData has them when nothing else is said. When the document has no such map, I do not make one, and only the numbers of the clients are known. For another map, or for a text inside another type, send `compareFrom:to:people:text:` to the history, and inspect the answer.

"
Class {
	#name : 'YHistoryComparisonPresenter',
	#superclass : 'SpPresenter',
	#instVars : [
		'history',
		'names',
		'older',
		'newer',
		'result'
	],
	#category : 'Yjs-Tools-Inspector',
	#package : 'Yjs-Tools',
	#tag : 'Inspector'
}

{ #category : 'comparing' }
YHistoryComparisonPresenter >> compare [
	"The two revisions can be chosen in any order."

	| people |
	(names selectedItem isNil or: [ older selectedItem isNil or: [ newer selectedItem isNil ] ]) ifTrue: [ ^ self ].
	people := self people.
	[
		result comparison: (history
				 compareFrom: (older selectedItem min: newer selectedItem)
				 to: (older selectedItem max: newer selectedItem)
				 people: people
				 text: [ :document | document getText: names selectedItem ]) ] ensure: [ people ifNotNil: [ people stop ] ]
]

{ #category : 'initialization' }
YHistoryComparisonPresenter >> connectPresenters [

	names items ifNotEmpty: [ names selectIndex: 1 ].
	older selectIndex: 1.
	newer selectIndex: newer items size.
	{
		names.
		older.
		newer } do: [ :each | each whenSelectedItemChangedDo: [ self compare ] ].
	self compare
]

{ #category : 'layout' }
YHistoryComparisonPresenter >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  spacing: 4;
		  add: (SpBoxLayout newLeftToRight
				   spacing: 4;
				   add: 'Text' expand: false;
				   add: names;
				   add: 'From' expand: false;
				   add: older;
				   add: 'To' expand: false;
				   add: newer;
				   yourself)
		  expand: false;
		  add: result;
		  yourself
]

{ #category : 'initialization' }
YHistoryComparisonPresenter >> initializePresenters [

	| revisions |
	revisions := (0 to: history size) asOrderedCollection.
	names := self newDropList.
	names items: self textNames.
	older := self newDropList.
	newer := self newDropList.
	{
		older.
		newer } do: [ :each |
			each
				items: revisions;
				display: [ :index | self nameOf: index ] ].
	result := self instantiate: YTextComparisonPresenter
]

{ #category : 'private' }
YHistoryComparisonPresenter >> nameOf: anInteger [

	| entry |
	anInteger isZero ifTrue: [ ^ '0: start' ].
	entry := history entries at: anInteger ifAbsent: [ ^ anInteger printString ].
	^ String streamContents: [ :stream |
			  stream
				  print: anInteger;
				  nextPutAll: ': '.
			  entry time printHMSOn: stream.
			  entry origin ifNotNil: [ :origin |
					  stream
						  space;
						  nextPutAll: (origin displayString truncateWithElipsisTo: 40) ] ]
]

{ #category : 'accessing' }
YHistoryComparisonPresenter >> names [

	^ names
]

{ #category : 'accessing' }
YHistoryComparisonPresenter >> newer [

	^ newer
]

{ #category : 'accessing' }
YHistoryComparisonPresenter >> older [

	^ older
]

{ #category : 'comparing' }
YHistoryComparisonPresenter >> people [
	"Answer who the document knows, or nil. Asking for a map that is not there would add it to what the document shows."

	^ (history document roots includesKey: YPermanentUserData usersName) ifTrue: [
			  [ YPermanentUserData on: history document ]
				  on: YError
				  do: [ :error | error return: nil ] ]
]

{ #category : 'accessing' }
YHistoryComparisonPresenter >> result [

	^ result
]

{ #category : 'initialization' }
YHistoryComparisonPresenter >> setModelBeforeInitialization: aHistory [

	history := aHistory
]

{ #category : 'accessing' }
YHistoryComparisonPresenter >> textNames [
	"Answer the names of the roots that are texts. Of a root that nobody asked for yet, the kind is not known."

	^ history document critical: [
			  history document roots associations asOrderedCollection
				  select: [ :each | each value class = YText ]
				  thenCollect: [ :each | each key ] ]
]
