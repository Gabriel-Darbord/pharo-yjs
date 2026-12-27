"
I tell who can have changed an attribute of a text when the document does not say which of my `candidates` it was, or when several of them did the same. Each candidate is a YAttribution: a client that set the attribute, or the labels of who removed a mark.

My labels are those of all candidates. I am #known only when each candidate has the same one label. My client is nil even then, because one label can have several clients.

```smalltalk
(YAttribution anyOf: {
	 (YAttribution client: 7 labels: #( 'user a' )).
	 (YAttribution client: 8 labels: #( 'user b' )) }) name. ""'user a or user b'""
```
"
Class {
	#name : 'YDoubtfulAttribution',
	#superclass : 'YAttribution',
	#instVars : [
		'candidates'
	],
	#category : 'Yjs-Core-History',
	#package : 'Yjs-Core',
	#tag : 'History'
}

{ #category : 'comparing' }
YDoubtfulAttribution >> = anObject [

	^ super = anObject and: [ candidates = anObject candidates ]
]

{ #category : 'accessing' }
YDoubtfulAttribution >> candidates [
	"Answer a YAttribution for each of those who can have done it."

	^ candidates
]

{ #category : 'accessing' }
YDoubtfulAttribution >> explanation [
	"Answer a sentence with the evidence."

	^ 'one of these, or several: ' , ('; ' join: (candidates collect: [ :each | each explanation ]))
]

{ #category : 'comparing' }
YDoubtfulAttribution >> hash [

	^ super hash bitXor: candidates hash
]

{ #category : 'testing' }
YDoubtfulAttribution >> isAmbiguous [

	^ labels isNotEmpty and: [ self isKnown not ]
]

{ #category : 'testing' }
YDoubtfulAttribution >> isDeletion [

	^ candidates allSatisfy: [ :each | each isDeletion ]
]

{ #category : 'testing' }
YDoubtfulAttribution >> isKnown [
	"Answer whether it was the same label in any case."

	^ labels size = 1 and: [ candidates allSatisfy: [ :each | each labels = labels ] ]
]

{ #category : 'accessing' }
YDoubtfulAttribution >> name [

	^ self label ifNil: [ ' or ' join: (candidates collect: [ :each | each name ]) ]
]

{ #category : 'initialization' }
YDoubtfulAttribution >> setCandidates: anArray [

	candidates := anArray.
	self setClient: nil labels: (anArray flatCollect: [ :each | each labels ]) asOrderedCollection removeDuplicates asArray
]
