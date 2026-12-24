"
I show the changes in a YHistory, and below them what the document held after the one that is selected.

"
Class {
	#name : 'YHistoryPresenter',
	#superclass : 'SpPresenter',
	#instVars : [
		'history',
		'table',
		'text'
	],
	#category : 'Yjs-Tools-Inspector',
	#package : 'Yjs-Tools',
	#tag : 'Inspector'
}

{ #category : 'initialization' }
YHistoryPresenter >> connectPresenters [

	table whenSelectionChangedDo: [ :selection | self show: selection selectedItem ].
	table items ifNotEmpty: [ :items | table selectIndex: items size ]
]

{ #category : 'layout' }
YHistoryPresenter >> defaultLayout [

	^ SpPanedLayout newTopToBottom
		  add: table;
		  add: text;
		  yourself
]

{ #category : 'initialization' }
YHistoryPresenter >> initializePresenters [

	table := self newTable.
	table
		beResizable;
		addColumn: (SpStringTableColumn title: 'Time' evaluated: [ :each | self timeOf: each ]);
		addColumn: (SpStringTableColumn title: 'Origin' evaluated: [ :each | each origin displayString ]);
		addColumn:
			(SpStringTableColumn
				 title: 'Clients'
				 evaluated: [ :each | ', ' join: (each clients collect: [ :client | client printString ]) ]);
		addColumn: (SpStringTableColumn title: 'Bytes' evaluated: [ :each | each update size printString ]);
		items: history entries asOrderedCollection.
	text := self newText.
	text beNotEditable
]

{ #category : 'initialization' }
YHistoryPresenter >> setModelBeforeInitialization: aHistory [

	history := aHistory
]

{ #category : 'showing' }
YHistoryPresenter >> show: anEntry [

	text text: (anEntry ifNil: [ '' ] ifNotNil: [ YJsonWriter stringFrom: (history documentAfter: anEntry) asPlainValue ])
]

{ #category : 'accessing' }
YHistoryPresenter >> table [

	^ table
]

{ #category : 'accessing' }
YHistoryPresenter >> text [

	^ text
]

{ #category : 'private' }
YHistoryPresenter >> timeOf: anEntry [

	^ String streamContents: [ :stream |
			  anEntry time
				  printYMDOn: stream;
				  printHMSOn: (stream
						   space;
						   yourself) ]
]
