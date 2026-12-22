public import Buffer
public import Buffer_Linear
public import Buffer_Sharing
public import Hash_Table
public import Hash_Table_Indexed
public import Memory
import Set
public import Set_Ordered
public import Storage
public import Test

extension Test.Trait {
    public typealias Tags = __SetOrdered<
        Buffer<
            Hash.Indexed<
                Buffer<Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Swift.String>>.Linear
            >
        >.Shared
    >
}
