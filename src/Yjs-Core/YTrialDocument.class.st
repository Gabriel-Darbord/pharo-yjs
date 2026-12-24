"
I am a copy of a document, to see how large it becomes by an update. The document itself does not change.

```smalltalk
| document other trial |
document := YDocument new.
(document getText: 'text') add: 'Hello'.
other := YDocument fromUpdate: document asUpdate.
(other getText: 'text') add: ' World'.
trial := YTrialDocument of: document.
trial applyUpdate: other asUpdate.
trial asUpdate size > document asUpdate size. ""true""
```

A document that only reads what another one wrote can be smaller: it joins items that the other one keeps apart, such as those that an undo brought back. So I have the same items as the document, one for one, with the marks that decide what is joined and what is thrown away.

When the document may keep what is deleted, I cannot know for which items it does. Then I keep all and join nothing, and the document is not larger than I am.
"
Class {
	#name : 'YTrialDocument',
	#superclass : 'YDocument',
	#instVars : [
		'isJoining'
	],
	#category : 'Yjs-Core-Document',
	#package : 'Yjs-Core',
	#tag : 'Document'
}

{ #category : 'instance creation' }
YTrialDocument class >> of: aDocument [

	^ self new
		  setOriginal: aDocument;
		  yourself
]

{ #category : 'testing' }
YTrialDocument >> isJoining [

	^ isJoining
]

{ #category : 'initialization' }
YTrialDocument >> setOriginal: aDocument [

	isJoining := isCollecting := false.
	self applyUpdate: aDocument asUpdate.
	store structsDo: [ :each | each isItem ifTrue: [ each takeMarksOf: (aDocument store structAt: each id) ] ].
	isJoining := isCollecting := aDocument mayKeepDeleted not
]
