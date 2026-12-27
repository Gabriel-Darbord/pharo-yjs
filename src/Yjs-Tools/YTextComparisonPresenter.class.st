"
I show the pieces of a YTextComparison in their order, with who wrote and who removed each. Below them is what is known about the one that is selected. Without a selection it is the whole report, which also says what cannot be known.

"
Class {
	#name : 'YTextComparisonPresenter',
	#superclass : 'SpPresenter',
	#instVars : [
		'comparison',
		'table',
		'text'
	],
	#category : 'Yjs-Tools-Inspector',
	#package : 'Yjs-Tools',
	#tag : 'Inspector'
}

{ #category : 'private' }
YTextComparisonPresenter >> changeOf: aSpan [

	aSpan isFormatted ifTrue: [ ^ 'formatted' ].
	^ aSpan isKept
		  ifTrue: [ '' ]
		  ifFalse: [ aSpan kind asString ]
]

{ #category : 'accessing' }
YTextComparisonPresenter >> comparison [

	^ comparison
]

{ #category : 'accessing' }
YTextComparisonPresenter >> comparison: aComparison [

	comparison := aComparison.
	table items: aComparison spans asOrderedCollection.
	self show: nil
]

{ #category : 'initialization' }
YTextComparisonPresenter >> connectPresenters [

	table whenSelectionChangedDo: [ :selection | self show: selection selectedItem ].
	comparison ifNotNil: [ self comparison: comparison ]
]

{ #category : 'private' }
YTextComparisonPresenter >> contentOf: aSpan [

	^ ((String streamContents: [ :stream | aSpan describeContentOn: stream ]) withLineEndings: ' ') truncateWithElipsisTo: 200
]

{ #category : 'layout' }
YTextComparisonPresenter >> defaultLayout [

	^ SpPanedLayout newTopToBottom
		  add: table;
		  add: text;
		  yourself
]

{ #category : 'showing' }
YTextComparisonPresenter >> evidenceOf: aSpan [

	^ String streamContents: [ :stream |
			  aSpan describeOn: stream.
			  stream
				  cr;
				  nextPutAll: 'Written: ';
				  nextPutAll: aSpan insertion explanation;
				  cr.
			  aSpan deletion ifNotNil: [ :deletion |
					  stream
						  nextPutAll: 'Removed: ';
						  nextPutAll: deletion explanation;
						  cr ].
			  aSpan formatting keysAndValuesDo: [ :key :attribution |
					  stream
						  nextPutAll: 'Formatted with ';
						  nextPutAll: key;
						  nextPutAll: ': ';
						  nextPutAll: attribution explanation;
						  cr ].
			  stream
				  nextPutAll: 'Elements: ';
				  print: aSpan length;
				  nextPutAll: ' from ';
				  print: aSpan id ]
]

{ #category : 'initialization' }
YTextComparisonPresenter >> initializePresenters [

	table := self newTable.
	table
		beResizable;
		addColumn: (SpStringTableColumn title: 'Change' evaluated: [ :each | self changeOf: each ]);
		addColumn: (SpStringTableColumn title: 'Before' evaluated: [ :each | self positionTextOf: each positionBefore ]);
		addColumn: (SpStringTableColumn title: 'After' evaluated: [ :each | self positionTextOf: each positionAfter ]);
		addColumn: (SpStringTableColumn title: 'Content' evaluated: [ :each | self contentOf: each ]);
		addColumn: (SpStringTableColumn title: 'Written by' evaluated: [ :each | each insertion name ]);
		addColumn: (SpStringTableColumn
				 title: 'Removed by'
				 evaluated: [ :each | each deletion ifNil: [ '' ] ifNotNil: [ :deletion | deletion name ] ]).
	text := self newText.
	text beNotEditable
]

{ #category : 'private' }
YTextComparisonPresenter >> positionTextOf: aPosition [
	"It is not known behind something that was lost."

	^ aPosition ifNil: [ '?' ] ifNotNil: [ aPosition printString ]
]

{ #category : 'initialization' }
YTextComparisonPresenter >> setModelBeforeInitialization: aComparison [

	comparison := aComparison
]

{ #category : 'showing' }
YTextComparisonPresenter >> show: aSpan [

	text text: (aSpan ifNil: [ comparison report ] ifNotNil: [ self evidenceOf: aSpan ])
]

{ #category : 'accessing' }
YTextComparisonPresenter >> table [

	^ table
]

{ #category : 'accessing' }
YTextComparisonPresenter >> text [

	^ text
]
